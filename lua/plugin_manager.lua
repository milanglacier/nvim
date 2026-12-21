local M = {}

---@type table<string, fun(data: vim.event.packchanged.data)>
local build_hooks = {}
---@type table<string, vim.event.packchanged.data>
local early_pack_events = {}
local is_loading_plugins = true

-- On a fresh install with nvim-pack-lock.json present, the very first
-- vim.pack.add() call installs every plugin from the lockfile at once and fires
-- PackChanged before later plugin files have run to register their hooks. We
-- use a metatable so plugin files can still register hooks with a plain table
-- assignment (`build_hooks[name] = fn`), while intercepting that assignment to
-- run any install event that already fired earlier in this startup.
---@type table<string, fun(data: vim.event.packchanged.data)>
M.build_hooks = setmetatable({}, {
    __index = build_hooks,
    __newindex = function(_, name, fn)
        build_hooks[name] = fn
        local early_event = early_pack_events[name]
        if early_event and fn then
            early_pack_events[name] = nil
            fn(early_event)
        end
    end,
})

local augroup = vim.api.nvim_create_augroup('user_pack_hooks', { clear = true })
local lazy_augroup = vim.api.nvim_create_augroup('user_pack_lazy', { clear = true })

---@param event string | string[]
---@param callback fun(ev: vim.api.keyset.create_autocmd.callback_args)
---@param opts? { pattern?: string | string[], desc?: string, nested?: boolean }
function M.on_event(event, callback, opts)
    opts = opts or {}
    vim.api.nvim_create_autocmd(event, {
        group = lazy_augroup,
        once = true,
        pattern = opts.pattern,
        desc = opts.desc,
        nested = opts.nested,
        callback = callback,
    })
end

---@param fn fun()
---@return fun()
function M.run_once(fn)
    local has_run = false
    return function()
        if has_run then
            return
        end
        has_run = true
        fn()
    end
end

vim.api.nvim_create_autocmd('PackChanged', {
    group = augroup,
    callback = function(ev)
        local data = ev.data
        if data.kind ~= 'install' and data.kind ~= 'update' then
            return
        end

        local name = data.spec.name
        local hook = build_hooks[name]
        if hook then
            hook(data)
        elseif is_loading_plugins then
            early_pack_events[name] = data
        end
    end,
})

package.loaded['plugin_manager'] = M

require 'plugins.colorscheme'
require 'plugins.utils'
require 'plugins.cli_tools'
require 'plugins.treesitter'
require 'plugins.lsp'
require 'plugins.org'
require 'plugins.langs'
require 'plugins.text_edit'
require 'plugins.ui'
require 'plugins.fuzzy_finder'
require 'plugins.snacks'
require 'plugins.dap'
require 'plugins.completion'

-- Stop recording and drop leftover events for plugins that have no build hook,
-- now that every plugin file has had a chance to register its hook.
is_loading_plugins = false
early_pack_events = {}

return M
