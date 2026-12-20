local M = {}

local augroup = vim.api.nvim_create_augroup('user_pack_loader', { clear = true })
local plug_dir = vim.fs.joinpath(vim.fn.stdpath 'data', 'site', 'pack', 'core', 'opt')

---@type (string | vim.pack.Spec)[]
local pending_specs = {}
---@type string[]
local eager_queue = {}
local flushed = false
local did_very_lazy = false

---@type table<string, boolean>
local loaded = {}
---@type table<string, fun()>
local configs = {}
---@type table<string, fun(data: table)>
local build_hooks = {}
---@type table<string, string[]>
local plugin_cmds = {}
---@type table<string, string[]>
local event_plugins = {}
---@type table<string, string>
local module_map = {}

local loader_installed = false

local function noop() end

---@param value string | string[]
---@return string[]
local function to_list(value)
    return type(value) == 'table' and value or { value }
end

local EVENT_MAPPINGS = {
    VeryLazy = { id = 'VeryLazy', event = 'User', pattern = 'VeryLazy' },
    LazyFile = { id = 'LazyFile', event = { 'BufReadPost', 'BufNewFile', 'BufWritePre' } },
}

local EVENT_TRIGGERS = {
    FileType = 'BufReadPost',
    BufReadPost = 'BufReadPre',
}

---@param spec string
---@return { id: string, event: string | string[], pattern?: string }
local function parse_event(spec)
    if EVENT_MAPPINGS[spec] then
        return EVENT_MAPPINGS[spec]
    end
    local event, pattern = spec:match '^(%w+)%s+(.*)$'
    if event then
        return { id = spec, event = event, pattern = pattern }
    end
    return { id = spec, event = spec }
end

---@param event string
---@return table<string, true>
local function get_augroups(event)
    local groups = {}
    for _, ac in ipairs(vim.api.nvim_get_autocmds { event = event }) do
        if ac.group_name then
            groups[ac.group_name] = true
        end
    end
    return groups
end

---@param event string
---@param buf integer
---@param data any
---@return { event: string, exclude: table<string, true>?, buffer: integer, data: any }[]
local function get_event_state(event, buf, data)
    local states = {}
    while event do
        table.insert(states, 1, {
            event = event,
            exclude = event ~= 'FileType' and get_augroups(event) or nil,
            buffer = buf,
            data = data,
        })
        data = nil
        event = EVENT_TRIGGERS[event]
    end
    return states
end

---@param states { event: string, exclude: table<string, true>?, buffer: integer, data: any }[]
local function replay_events(states)
    for _, s in ipairs(states) do
        if s.buffer and not vim.api.nvim_buf_is_valid(s.buffer) then
            return
        end
        if s.exclude == nil then
            vim.api.nvim_exec_autocmds(s.event, {
                buffer = s.buffer,
                modeline = false,
                data = s.data,
            })
        else
            local seen = {}
            for _, ac in ipairs(vim.api.nvim_get_autocmds { event = s.event }) do
                local group = ac.group_name
                if group and not s.exclude[group] and not seen[group] then
                    seen[group] = true
                    vim.api.nvim_exec_autocmds(s.event, {
                        buffer = s.buffer,
                        group = group,
                        modeline = false,
                        data = s.data,
                    })
                end
            end
        end
    end
end

---@param names string[]
---@return boolean
local function has_unloaded(names)
    for _, name in ipairs(names) do
        if not loaded[name] then
            return true
        end
    end
    return false
end

---@param name string
---@return boolean
local function load_one(name)
    if loaded[name] then
        return false
    end
    loaded[name] = true

    local stubs = plugin_cmds[name]
    if stubs then
        plugin_cmds[name] = nil
        for _, cmd in ipairs(stubs) do
            pcall(vim.api.nvim_del_user_command, cmd)
        end
    end

    vim.cmd.packadd {
        vim.fn.escape(name, ' '),
        bang = vim.v.vim_did_init == 0,
        magic = { file = false },
    }

    if vim.v.vim_did_init == 1 then
        local after_paths =
            vim.fn.glob(vim.fs.joinpath(plug_dir, name, 'after', 'plugin', '**', '*.{vim,lua}'), false, true)
        for _, path in ipairs(after_paths) do
            vim.cmd.source { path, magic = { file = false } }
        end
    end

    local cfg = configs[name]
    if cfg then
        configs[name] = nil
        cfg()
    end

    return true
end

---@param modname string
---@return string?
local function find_plugin_for_module(modname)
    local key = modname:gsub('/', '.')
    while key do
        local plugin = module_map[key]
        if plugin then
            return plugin
        end
        key = key:match '^(.+)%.[^.]+$'
    end
end

local function module_loader(modname)
    local plugin = find_plugin_for_module(modname)
    if not plugin or loaded[plugin] then
        return nil
    end

    M.load(plugin)

    local mod = package.loaded[modname]
    if mod ~= nil then
        return function()
            return mod
        end
    end

    for _, loader in ipairs(package.loaders) do
        if loader == module_loader then
            break
        end
        local res = loader(modname)
        if type(res) == 'function' then
            return res
        end
    end
end

---@param specs (string | vim.pack.Spec)[]
function M.add(specs)
    if flushed then
        vim.pack.add(specs, { confirm = false, load = noop })
    else
        vim.list_extend(pending_specs, specs)
    end
end

---@param name string
---@param fn fun(data: table)
function M.on_build(name, fn)
    build_hooks[name] = fn
end

---@param name string
---@param fn fun()
function M.config(name, fn)
    configs[name] = fn
end

---@param names string | string[]
---@return boolean
function M.load(names)
    local list = to_list(names)
    if not flushed then
        vim.list_extend(eager_queue, list)
        return false
    end

    local any_loaded = false
    for _, name in ipairs(list) do
        if load_one(name) then
            any_loaded = true
        end
    end
    return any_loaded
end

---@param name string
---@return boolean
function M.is_loaded(name)
    return loaded[name] == true
end

---@return boolean
function M.is_flushed()
    return flushed
end

---@param names string | string[]
---@param events string | string[]
function M.on_event(names, events)
    local name_list = to_list(names)
    for _, spec in ipairs(to_list(events)) do
        local ev = parse_event(spec)
        if ev.id == 'VeryLazy' and did_very_lazy then
            M.load(name_list)
        else
            if not event_plugins[ev.id] then
                event_plugins[ev.id] = {}
                local done = false
                vim.api.nvim_create_autocmd(ev.event, {
                    group = augroup,
                    once = true,
                    pattern = ev.pattern,
                    callback = function(args)
                        local plugins = event_plugins[ev.id]
                        if done or not plugins then
                            return
                        end
                        done = true
                        if not has_unloaded(plugins) then
                            return
                        end
                        if ev.id == 'VeryLazy' then
                            M.load(plugins)
                            return
                        end
                        local states = get_event_state(args.event, args.buf, args.data)
                        if M.load(plugins) then
                            replay_events(states)
                        end
                    end,
                })
            end
            vim.list_extend(event_plugins[ev.id], name_list)
        end
    end
end

---@param names string | string[]
---@param fts string | string[]
function M.on_ft(names, fts)
    local events = vim.tbl_map(function(ft)
        return 'FileType ' .. ft
    end, to_list(fts))
    M.on_event(names, events)
end

---@param name string
---@param cmds string | string[]
function M.on_cmd(name, cmds)
    plugin_cmds[name] = plugin_cmds[name] or {}
    for _, cmd in ipairs(to_list(cmds)) do
        table.insert(plugin_cmds[name], cmd)
        vim.api.nvim_create_user_command(cmd, function(ev)
            local command = {
                cmd = cmd,
                bang = ev.bang or nil,
                mods = ev.smods,
                args = ev.fargs,
                count = ev.count >= 0 and ev.range == 0 and ev.count or nil,
            }
            if ev.range == 1 then
                command.range = { ev.line1 }
            elseif ev.range == 2 then
                command.range = { ev.line1, ev.line2 }
            end

            M.load(name)

            local info = vim.api.nvim_get_commands({})[cmd] or vim.api.nvim_buf_get_commands(0, {})[cmd]
            if not info then
                vim.notify(('Command `%s` not found after loading `%s`'):format(cmd, name), vim.log.levels.ERROR)
                return
            end

            command.nargs = info.nargs
            if ev.args and ev.args ~= '' and info.nargs and info.nargs:find '[1?]' then
                command.args = { ev.args }
            end
            vim.cmd(command)
        end, {
            bang = true,
            range = true,
            nargs = '*',
            complete = function(_, line)
                M.load(name)
                return vim.fn.getcompletion(line, 'cmdline')
            end,
        })
    end
end

---@param name string
---@param mods string | string[]
function M.on_module(name, mods)
    if not loader_installed then
        loader_installed = true
        table.insert(package.loaders, module_loader)
    end
    for _, mod in ipairs(to_list(mods)) do
        module_map[mod] = name
    end
end

function M.flush()
    if flushed then
        return
    end

    vim.api.nvim_create_autocmd('PackChanged', {
        group = augroup,
        callback = function(ev)
            local data = ev.data
            if data.kind ~= 'install' and data.kind ~= 'update' then
                return
            end
            local hook = build_hooks[data.spec.name]
            if hook then
                hook(data)
            end
        end,
    })

    if #pending_specs > 0 then
        vim.pack.add(pending_specs, { confirm = false, load = noop })
        pending_specs = {}
    end

    flushed = true

    if #eager_queue > 0 then
        local queue = eager_queue
        eager_queue = {}
        M.load(queue)
    end

    local function trigger_very_lazy()
        vim.schedule(function()
            if vim.v.exiting ~= vim.NIL then
                return
            end
            did_very_lazy = true
            vim.api.nvim_exec_autocmds('User', { pattern = 'VeryLazy', modeline = false })
        end)
    end

    if vim.v.vim_did_enter == 1 then
        trigger_very_lazy()
    else
        vim.api.nvim_create_autocmd('UIEnter', {
            group = augroup,
            once = true,
            callback = trigger_very_lazy,
        })
    end
end

return M
