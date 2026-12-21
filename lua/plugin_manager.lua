local augroup = vim.api.nvim_create_augroup('user_pack_hooks', { clear = true })

vim.api.nvim_create_autocmd('PackChanged', {
    group = augroup,
    callback = function(ev)
        local data = ev.data
        if data.kind ~= 'install' and data.kind ~= 'update' then
            return
        end

        local name = data.spec.name
        if name == 'nvim-treesitter' then
            vim.cmd.packadd 'nvim-treesitter'
            if TS_Parsers then
                require('nvim-treesitter').install(TS_Parsers):wait(300000)
            end
            require('nvim-treesitter').update():wait(300000)
        elseif name == 'blink.cmp' and Milanglacier.blink_use_main then
            local res = vim.system({ 'cargo', 'build', '--release' }, { cwd = data.path }):wait()
            if res.code ~= 0 then
                vim.notify('Failed to build blink.cmp:\n' .. (res.stderr or ''), vim.log.levels.ERROR)
            end
        elseif name == 'telescope-fzf-native.nvim' then
            local res = vim.system({ 'make' }, { cwd = data.path }):wait()
            if res.code ~= 0 then
                vim.notify('Failed to build telescope-fzf-native.nvim:\n' .. (res.stderr or ''), vim.log.levels.ERROR)
            end
        end
    end,
})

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
