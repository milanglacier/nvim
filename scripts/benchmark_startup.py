#!/usr/bin/env python3
"""Benchmark Neovim startup time (UIEnter CPU time, matching lazy.nvim) and
per-plugin startup load time for vim.pack branches.

Works under main (lazy.nvim), feat/vim-pack (lazy), and feat/vim-pack-no-lazy
(eager), either on the current working tree or across multiple git branches.
"""

import argparse
import fcntl
import json
import os
import pty
import re
import select
import shutil
import statistics
import struct
import subprocess
import sys
import tempfile
import termios
import time

UIENTER_PROBE_LUA = r"""
local ffi = require('ffi')
pcall(ffi.cdef, [[
  typedef int clockid_t;
  typedef struct timespec {
    int64_t tv_sec;
    long    tv_nsec;
  } nanotime;
  int clock_gettime(clockid_t clk_id, struct timespec *tp);
]])

local function cputime_ms()
  local pnano = ffi.new('nanotime[1]')
  local clk_id = jit.os == 'OSX' and 12 or 2
  ffi.C.clock_gettime(clk_id, pnano)
  return tonumber(pnano[0].tv_sec) * 1e3 + tonumber(pnano[0].tv_nsec) / 1e6
end

local out_path = vim.env.BENCH_OUT
vim.api.nvim_create_autocmd('UIEnter', {
  once = true,
  callback = function()
    local ui_cpu = cputime_ms()
    vim.defer_fn(function()
      local vl_cpu = cputime_ms()
      local lazy_st = -1
      local ok, lazy = pcall(require, 'lazy')
      if ok and lazy.stats then
        lazy_st = lazy.stats().startuptime
      end
      local fh = assert(io.open(out_path, 'w'))
      fh:write(string.format('%.3f %.3f %.3f\n', ui_cpu, vl_cpu, lazy_st))
      fh:close()
      vim.cmd('qa!')
    end, 80)
  end,
})
"""

PLUGIN_PROFILE_PROBE_LUA = r"""
local hrtime = vim.uv.hrtime
local fs_normalize = vim.fs.normalize
local loader_find = vim.loader.find
local opt_root = fs_normalize(vim.fs.joinpath(vim.fn.stdpath('data'), 'site', 'pack', 'core', 'opt'))
local opt_prefix = opt_root .. '/'

local tracking = true
local in_resolve = false
local stack = {}
local plugin_ns = {}
local plugin_loaded = {}
local wrapped_funcs = setmetatable({}, { __mode = 'k' })
local mod_owner_cache = {}

local function resolve_owner(modname)
  if in_resolve then
    return nil
  end
  if mod_owner_cache[modname] ~= nil then
    return mod_owner_cache[modname] or nil
  end
  in_resolve = true
  local ok, res = pcall(loader_find, modname)
  in_resolve = false
  local found = ok and res and res[1] or nil
  if found and found.modpath then
    local path = fs_normalize(found.modpath)
    if vim.startswith(path, opt_prefix) then
      local name = path:sub(#opt_prefix + 1):match('^([^/]+)')
      if name then
        mod_owner_cache[modname] = name
        return name
      end
    end
  end
  return nil
end

local function push_frame(name)
  local frame = { name = name, start = hrtime(), child_ns = 0 }
  stack[#stack + 1] = frame
  return frame
end

local function pop_frame(frame, resolved_name)
  local now = hrtime()
  stack[#stack] = nil
  local name = frame.name or resolved_name
  local total = now - frame.start
  local self_ns = total - frame.child_ns
  if self_ns < 0 then
    self_ns = 0
  end
  if name and tracking then
    plugin_ns[name] = (plugin_ns[name] or 0) + self_ns
    plugin_loaded[name] = true
  end
  local parent = stack[#stack]
  if parent then
    parent.child_ns = parent.child_ns + total
  end
end

local WRAP_METHODS = {
  'setup',
  'activate',
  'register_ui_select',
  'lazy_load',
  'add',
  'register_text_objects',
  'create_codex_meta',
  'create_pi_meta',
  'load_extension',
}

local function wrap_module_methods(mod, owner)
  if type(mod) ~= 'table' or not owner then
    return
  end
  for _, method in ipairs(WRAP_METHODS) do
    local fn = rawget(mod, method)
    if type(fn) == 'function' and not wrapped_funcs[fn] then
      local wrapped = function(...)
        if not tracking then
          return fn(...)
        end
        local frame = push_frame(owner)
        local results = { pcall(fn, ...) }
        pop_frame(frame, owner)
        if not results[1] then
          error(results[2], 0)
        end
        return unpack(results, 2, table.maxn(results))
      end
      wrapped_funcs[wrapped] = true
      wrapped_funcs[fn] = true
      rawset(mod, method, wrapped)
    end
  end
end

local function spec_name(spec)
  if type(spec) == 'table' and spec.name then
    return spec.name
  end
  local src = type(spec) == 'table' and spec.src or spec
  if type(src) ~= 'string' then
    return nil
  end
  return src:gsub('%.git$', ''):match('[^/]+$')
end

-- Wrap vim.pack.add to measure eager packadd time per plugin (and ignore noop lazy registration)
local orig_pack_add = vim.pack.add
vim.pack.add = function(specs, opts)
  local is_noop_load = opts and vim.is_callable(opts.load)
  if not tracking or is_noop_load or not vim.islist(specs) then
    return orig_pack_add(specs, opts)
  end
  local t0 = hrtime()
  local ret = orig_pack_add(specs, opts)
  local elapsed = hrtime() - t0
  if #specs > 0 then
    local share = elapsed / #specs
    for _, s in ipairs(specs) do
      local name = spec_name(s)
      if name then
        plugin_ns[name] = (plugin_ns[name] or 0) + share
        plugin_loaded[name] = true
      end
    end
  end
  return ret
end

-- Wrap global require to measure module load + setup time, and hook lua/pack.lua if present
local orig_require = _G.require
local pack_hooked = false

_G.require = function(modname)
  if not tracking or package.loaded[modname] ~= nil then
    local mod = orig_require(modname)
    return mod
  end

  local owner = resolve_owner(modname)
  local frame = push_frame(owner)
  local ok, mod = pcall(orig_require, modname)
  if ok and not owner then
    owner = resolve_owner(modname)
  end
  pop_frame(frame, owner)

  if not ok then
    error(mod, 0)
  end

  if owner then
    wrap_module_methods(mod, owner)
  end

  -- If this branch uses lua/pack.lua, also wrap pack.config so each plugin's config body is timed
  if modname == 'pack' and not pack_hooked and type(mod) == 'table' and type(mod.config) == 'function' then
    pack_hooked = true
    local orig_config = mod.config
    mod.config = function(name, fn)
      if type(fn) ~= 'function' then
        return orig_config(name, fn)
      end
      return orig_config(name, function(...)
        if not tracking then
          return fn(...)
        end
        local cframe = push_frame(name)
        local res = { pcall(fn, ...) }
        pop_frame(cframe, name)
        if not res[1] then
          error(res[2], 0)
        end
        return unpack(res, 2, table.maxn(res))
      end)
    end
    local orig_load = mod.load
    mod.load = function(names)
      if tracking and mod.is_flushed and mod.is_flushed() then
        local list = type(names) == 'table' and names or { names }
        local any_loaded = false
        for _, n in ipairs(list) do
          local frame = push_frame(n)
          local ok_l, res_l = pcall(orig_load, n)
          pop_frame(frame, n)
          if not ok_l then
            error(res_l, 0)
          end
          if res_l then
            any_loaded = true
          end
        end
        return any_loaded
      end
      return orig_load(names)
    end
  end

  return mod
end

local out_path = vim.env.PROFILE_OUT
vim.api.nvim_create_autocmd('UIEnter', {
  once = true,
  callback = function()
    tracking = false
    local out = { plugins = {} }
    for name, _ in pairs(plugin_loaded) do
      out.plugins[name] = (plugin_ns[name] or 0) / 1e6
    end
    local fh = assert(io.open(out_path, 'w'))
    fh:write(vim.json.encode(out))
    fh:close()
    vim.defer_fn(function()
      vim.cmd('qa!')
    end, 20)
  end,
})
"""


def detect_manager(cfg_nvim_dir):
    if os.path.exists(os.path.join(cfg_nvim_dir, "lua", "pack.lua")):
        return "vim.pack (lazy)"
    init_path = os.path.join(cfg_nvim_dir, "init.lua")
    if os.path.exists(init_path):
        with open(init_path) as f:
            if "lazy.nvim" in f.read():
                return "lazy.nvim"
    return "vim.pack (no-lazy)"


def run_pty_nvim(cmd, env, timeout=15.0):
    master_fd, slave_fd = pty.openpty()
    fcntl.ioctl(slave_fd, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 80, 0, 0))
    proc = subprocess.Popen(
        cmd,
        stdin=slave_fd,
        stdout=slave_fd,
        stderr=slave_fd,
        env=env,
        close_fds=True,
        start_new_session=True,
    )
    os.close(slave_fd)

    buf = bytearray()
    deadline = time.perf_counter() + timeout
    while proc.poll() is None and time.perf_counter() < deadline:
        r, _, _ = select.select([master_fd], [], [], 0.05)
        if r:
            try:
                chunk = os.read(master_fd, 65536)
                if not chunk:
                    break
                buf.extend(chunk)
            except OSError:
                break
    os.close(master_fd)

    # Neovim closes the terminal before its process has fully exited (it still
    # writes shada and stops jobs), so the loop above can end while Neovim is
    # still shutting down. Wait for the exit instead of checking only once.
    try:
        proc.wait(timeout=max(0.0, deadline - time.perf_counter()))
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait()
        # Show escape sequences as text, so printing them does not redraw or
        # query the terminal that runs this script.
        tail = buf[-800:].decode("utf-8", errors="replace").replace("\x1b", "^[")
        raise RuntimeError(f"Timeout ({timeout}s) running {cmd}\nLast PTY output:\n{tail}")


def parse_startuptime_plugins(log_path, opt_root):
    """Sum self time of `sourcing .../site/pack/core/opt/<plugin>/...` entries."""
    totals = {}
    prefix = os.path.realpath(opt_root).rstrip("/") + "/"
    alt_prefix = opt_root.rstrip("/") + "/"
    line_re = re.compile(r"^\s*[\d.]+\s+[\d.]+\s+([\d.]+):\s+sourcing\s+(.+)$")

    if not os.path.exists(log_path):
        return totals

    with open(log_path) as f:
        for line in f:
            if "NVIM STARTED" in line:
                break
            m = line_re.match(line)
            if not m:
                continue
            self_ms = float(m.group(1))
            path = m.group(2).strip()
            for pfx in (prefix, alt_prefix):
                if path.startswith(pfx):
                    name = path[len(pfx) :].split("/", 1)[0]
                    if name:
                        totals[name] = totals.get(name, 0.0) + self_ms
                    break
    return totals


def bench_uienter(cfg_dir, state_dir, cache_dir, probe_path, target_file, runs, tmp_dir):
    out_file = os.path.join(tmp_dir, "uienter_out.txt")

    def one_run():
        if os.path.exists(out_file):
            os.remove(out_file)
        env = os.environ.copy()
        if cfg_dir is not None:
            env["XDG_CONFIG_HOME"] = cfg_dir
        env["XDG_STATE_HOME"] = state_dir
        env["XDG_CACHE_HOME"] = cache_dir
        env["BENCH_OUT"] = out_file
        env["TERM"] = "xterm-256color"

        cmd = ["nvim", "--cmd", f"lua dofile('{probe_path}')"]
        if target_file:
            cmd.append(target_file)
        run_pty_nvim(cmd, env)
        with open(out_file) as f:
            parts = f.read().strip().split()
        return float(parts[0]), float(parts[1]), float(parts[2])

    one_run()  # warmup
    ui_cpus, vl_cpus, lazy_sts = [], [], []
    for _ in range(runs):
        u, v, l = one_run()
        ui_cpus.append(u)
        vl_cpus.append(v)
        if l >= 0:
            lazy_sts.append(l)
    return ui_cpus, vl_cpus, lazy_sts


def profile_plugins(cfg_dir, state_dir, cache_dir, probe_path, target_file, tmp_dir, samples=3):
    data_home = os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share"))
    opt_root = os.path.join(data_home, "nvim", "site", "pack", "core", "opt")

    per_plugin_samples = {}
    for i in range(samples):
        out_file = os.path.join(tmp_dir, f"prof_{i}.json")
        st_file = os.path.join(tmp_dir, f"prof_st_{i}.log")
        for p in (out_file, st_file):
            if os.path.exists(p):
                os.remove(p)

        env = os.environ.copy()
        if cfg_dir is not None:
            env["XDG_CONFIG_HOME"] = cfg_dir
        env["XDG_STATE_HOME"] = state_dir
        env["XDG_CACHE_HOME"] = cache_dir
        env["PROFILE_OUT"] = out_file
        env["TERM"] = "xterm-256color"

        cmd = ["nvim", "--startuptime", st_file, "--cmd", f"lua dofile('{probe_path}')"]
        if target_file:
            cmd.append(target_file)
        run_pty_nvim(cmd, env)

        with open(out_file) as f:
            data = json.load(f)

        lua_times = data.get("plugins", {})
        src_times = parse_startuptime_plugins(st_file, opt_root)

        all_names = set(lua_times.keys()) | set(src_times.keys())
        for name in all_names:
            total = lua_times.get(name, 0.0) + src_times.get(name, 0.0)
            per_plugin_samples.setdefault(name, []).append(total)

    # Aggregate median across samples
    results = []
    for name, vals in per_plugin_samples.items():
        results.append((statistics.median(vals), name, len(vals)))
    results.sort(key=lambda x: (-x[0], x[1]))
    return results


def prepare_branch_config(repo, branch, tmp_dir):
    safe = re.sub(r"[^a-zA-Z0-9._-]", "_", branch)
    cfg_dir = os.path.join(tmp_dir, f"cfg_{safe}")
    nvim_dir = os.path.join(cfg_dir, "nvim")
    os.makedirs(nvim_dir, exist_ok=True)
    subprocess.run(
        f"git -C '{repo}' archive '{branch}' | tar -x -C '{nvim_dir}'",
        shell=True,
        check=True,
    )
    return cfg_dir, nvim_dir


def main():
    parser = argparse.ArgumentParser(description="Benchmark Neovim startup time (UIEnter CPU time)")
    parser.add_argument("--runs", type=int, default=7, help="Measured runs per scenario (default: 7)")
    parser.add_argument("--file", default="init.lua", help="Target file for file-open scenario (empty to skip)")
    parser.add_argument("--branches", nargs="*", default=[], help="Git branches to compare (default: current worktree)")
    args = parser.parse_args()

    repo = os.getcwd()
    target_file = None
    if args.file:
        target_file = os.path.abspath(args.file)
        if not os.path.exists(target_file):
            print(f"Error: target file not found: {target_file}", file=sys.stderr)
            sys.exit(1)

    tmp_dir = tempfile.mkdtemp(prefix="nvim-bench-")
    try:
        uienter_probe = os.path.join(tmp_dir, "uienter_probe.lua")
        with open(uienter_probe, "w") as f:
            f.write(UIENTER_PROBE_LUA)

        plugin_probe = os.path.join(tmp_dir, "plugin_probe.lua")
        with open(plugin_probe, "w") as f:
            f.write(PLUGIN_PROFILE_PROBE_LUA)

        targets = []
        if args.branches:
            for branch in args.branches:
                cfg_dir, nvim_dir = prepare_branch_config(repo, branch, tmp_dir)
                mgr = detect_manager(nvim_dir)
                targets.append((branch, mgr, cfg_dir))
        else:
            cur_branch = subprocess.run(
                ["git", "rev-parse", "--abbrev-ref", "HEAD"],
                capture_output=True,
                text=True,
            ).stdout.strip() or "worktree"
            mgr = detect_manager(repo)
            # Use current worktree directly (XDG_CONFIG_HOME inherited)
            targets.append((cur_branch, mgr, None))

        scenarios = [("empty startup", None)]
        if target_file:
            scenarios.append((f"open {os.path.basename(target_file)}", target_file))

        for sc_name, sc_file in scenarios:
            print(f"\n=== Scenario: {sc_name} ({args.runs} runs + 1 warmup) ===")
            print(
                f"{'Branch':<24} | {'Manager':<18} | {'UIEnter CPU':>11} | "
                f"{'min..max':>13} | {'Post-VeryLazy':>13} | {'lazy.stats':>10}"
            )
            print("-" * 104)

            per_plugin_reports = []
            for label, mgr, cfg_dir in targets:
                safe = re.sub(r"[^a-zA-Z0-9._-]", "_", label)
                state_dir = os.path.join(tmp_dir, f"state_{safe}")
                cache_dir = os.path.join(tmp_dir, f"cache_{safe}")
                os.makedirs(state_dir, exist_ok=True)
                os.makedirs(cache_dir, exist_ok=True)

                ui_cpus, vl_cpus, lazy_sts = bench_uienter(
                    cfg_dir, state_dir, cache_dir, uienter_probe, sc_file, args.runs, tmp_dir
                )
                l_str = f"{statistics.median(lazy_sts):.1f} ms" if lazy_sts else "-"
                print(
                    f"{label:<24} | {mgr:<18} | {statistics.median(ui_cpus):>8.1f} ms | "
                    f"{min(ui_cpus):5.1f}..{max(ui_cpus):5.1f} | "
                    f"{statistics.median(vl_cpus):>10.1f} ms | {l_str:>10}"
                )

                if mgr.startswith("vim.pack"):
                    plug_times = profile_plugins(
                        cfg_dir, state_dir, cache_dir, plugin_probe, sc_file, tmp_dir, samples=3
                    )
                    per_plugin_reports.append((label, mgr, plug_times))

            for label, mgr, plug_times in per_plugin_reports:
                total_ms = sum(t for t, _, _ in plug_times)
                print(
                    f"\n--- Startup-loaded plugins [{label} / {sc_name}] "
                    f"({len(plug_times)} plugins, sum={total_ms:.2f} ms, sorted desc) ---"
                )
                for ms, name, _ in plug_times:
                    print(f"  {ms:7.2f} ms  {name}")
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    main()
