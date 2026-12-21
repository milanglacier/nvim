local pm = require 'plugin_manager'

local M = {}

-- plugin: telescope.nvim and extensions
do
    pm.build_hooks['telescope-fzf-native.nvim'] = function(data)
        local res = vim.system({ 'make' }, { cwd = data.path }):wait()
        if res.code ~= 0 then
            vim.notify('Failed to build telescope-fzf-native.nvim:\n' .. (res.stderr or ''), vim.log.levels.ERROR)
        end
    end

    vim.pack.add({
        'https://github.com/nvim-telescope/telescope.nvim',
        'https://github.com/nvim-telescope/telescope-fzf-native.nvim',
        'https://github.com/nvim-telescope/telescope-ui-select.nvim',
        'https://github.com/nvim-telescope/telescope-dap.nvim',
    }, { confirm = false })

    local setup_telescope = pm.run_once(function()
        local telescope = require 'telescope'

        telescope.setup {
            pickers = {
                keymaps = {
                    modes = { 'n', 'i', 'c', 'x', 'v', 'o', '', '!' },
                },
                find_files = {
                    hidden = true,
                    find_command = function(_)
                        if 1 == vim.fn.executable 'rg' then
                            return { 'rg', '--files', '--color', 'never', '--iglob', '!.git' }
                        else
                            return { 'find', '.', '-type', 'f', '-not', '-path', '*/.git/*' }
                        end
                    end,
                },
            },
            defaults = {
                mappings = {
                    i = {
                        -- <C-t> open file in new tab
                        -- <C-v> open file in new vsplit
                        -- <tab> toggle selection and go to next item, used for making multi-selection
                        -- <s-tab> toggle selection and go to prev item, used for making multi-selection
                        -- <c-q> send all items to quickfix list
                        -- <a-q> send selected items to quickfix list
                        ['<C-s>'] = 'select_horizontal',
                        ['<C-b>'] = 'preview_scrolling_up',
                        ['<C-f>'] = 'preview_scrolling_down',
                        ['<C-/>'] = 'which_key',
                        ['<C-u>'] = false,
                        ['<C-k>'] = false,
                    },
                    n = {
                        ['t'] = 'select_tab',
                        ['s'] = 'select_horizontal',
                        ['v'] = 'select_vertical',
                        ['<C-b>'] = 'preview_scrolling_up',
                        ['<C-f>'] = 'preview_scrolling_down',
                    },
                },
                layout_strategy = 'vertical',
                layout_config = {
                    vertical = {
                        preview_cutoff = 30,
                    },
                },
                cache_picker = { num_pickers = 2, limit_entries = 100 },
                preview = {
                    filesize_limit = 2,
                },
                -- wrap_results = true,
            },
            extensions = {
                ['ui-select'] = {
                    require('telescope.themes').get_dropdown {},
                },
            },
        }

        if not pcall(telescope.load_extension, 'fzf') then
            vim.notify(
                'Failed to load telescope fzf extension, please install make and a C compiler.',
                vim.log.levels.ERROR
            )
        end

        if not pcall(telescope.load_extension, 'dap') then
            vim.notify(
                'Failed to load telescope dap extension. Please check your telescope installation and configuration.',
                vim.log.levels.ERROR
            )
        end

        telescope.load_extension 'projects'
        telescope.load_extension 'ui-select'
    end)

    M.setup = setup_telescope

    local function telescope_map(mode, lhs, cmd, desc)
        vim.keymap.set(mode, lhs, function()
            if mode == 'v' then
                -- Exit visual mode first so the '< and '> marks reflect the current selection.
                vim.api.nvim_feedkeys('\27', 'nx', false)
            end
            setup_telescope()
            vim.cmd(cmd)
        end, { desc = desc })
    end

    ---@diagnostic disable-next-line: duplicate-set-field
    vim.ui.select = function(...)
        setup_telescope()
        return vim.ui.select(...)
    end

    telescope_map('n', '<leader>ff', 'Telescope find_files')
    telescope_map('n', '<leader>fF', 'Telescope find_files no_ignore=true')
    telescope_map('n', '<leader>fg', 'Telescope live_grep')
    telescope_map('n', '<leader>fG', 'Telescope grep_string')
    telescope_map('n', '<leader>fb', 'Telescope buffers')
    telescope_map('n', '<leader>fh', 'Telescope help_tags')
    telescope_map('n', '<leader>fk', 'Telescope keymaps show_plug=false')

    telescope_map('n', '<leader>fc', 'Telescope commands')
    telescope_map('n', '<leader>fC', 'Telescope command_history')

    telescope_map('n', '<leader>fs', 'Telescope lsp_document_symbols')
    telescope_map('n', '<leader>fw', 'Telescope lsp_dynamic_workspace_symbols')
    telescope_map('n', '<leader>fr', 'Telescope registers')
    telescope_map('n', '<leader>fj', 'Telescope jumplist')
    telescope_map('n', '<leader>fo', 'Telescope oldfiles')
    telescope_map('n', '<leader>fT', 'Telescope treesitter')
    telescope_map('n', '<leader>ft', 'Telescope tags')
    telescope_map('n', '<leader>fm', 'Telescope marks')

    telescope_map('n', '<leader>fe', 'Telescope builtin include_extensions=true', 'Telescope extensions')

    telescope_map('n', '<leader>gml', 'Telescope git_commits', 'Git Log')
    telescope_map('n', '<leader>gmb', 'Telescope git_bcommits', 'Git Buffer Log')
    telescope_map('v', '<leader>gmb', 'Telescope git_bcommits_range', 'Git Hunk Log')
end

return M
