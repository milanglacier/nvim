local pm = require 'plugin_manager'

local M = {}

-- plugin: fzf-lua
do
    vim.pack.add({ 'https://github.com/ibhagwan/fzf-lua' }, { confirm = false })

    local setup_fzf = pm.run_once(function()
        local actions = require 'fzf-lua.actions'

        require('fzf-lua').setup {
            { 'border-fused' },

            winopts = {
                height = 0.85,
                width = 0.85,
                row = 0.5,
                col = 0.5,
                preview = {
                    layout = 'vertical',
                    -- give more spaces for file previewer
                    vertical = 'up:60%',
                    scrollbar = false,
                },
            },

            fzf_colors = true,
            fzf_opts = {
                ['--no-scrollbar'] = true,
                -- allow cycle from last item to first item
                ['--cycle'] = true,
                --  I usually use 4 for tab width. However I want to save
                --  more spaces for one-liner
                ['--tabstop'] = 2,
            },
            defaults = {
                -- formatter = "path.filename_first",
                formatter = 'path.dirname_first',
                -- don't show the suggestin tip for keybindings. I know everything.
                no_header_i = true,
            },

            keymap = {
                builtin = {
                    ['<c-f>'] = 'preview-page-down',
                    ['<c-b>'] = 'preview-page-up',
                    ['<C-/>'] = 'toggle-help',
                },
                fzf = {
                    -- standard ctrl-k behavior as in bash
                    ['ctrl-k'] = 'kill-line',
                    -- vim-sneak style jump to an entry
                    ['ctrl-x'] = 'jump',
                    -- select/unselect current item and move to next
                    -- selected items can be send to qflist together
                    -- ['tab'] = 'toggle+down',
                    -- ['btab'] = 'toggle+up',
                },
            },

            actions = {
                files = {
                    -- use the default keybindings
                    true,
                    ['alt-i'] = actions.toggle_ignore,
                    ['alt-h'] = actions.toggle_hidden,
                    ['enter'] = actions.file_edit_or_qf,
                    -- send selected items to qf
                    ['alt-q'] = actions.file_edit_or_qf,
                    -- send all items to qf
                    ['ctrl-q'] = { fn = actions.file_edit_or_qf, prefix = 'select-all+' },
                },
            },

            previewers = {
                builtin = {
                    syntax_limit_b = 1024 * 1000, -- 1MB
                },
            },

            files = {
                find_opts = [[-type f -not -path '*/\.git/*']],
                rg_opts = [[--color=never --files --hidden --follow -g "!.git"]],
                fd_opts = [[--color=never --type f --hidden --follow --exclude .git]],
                cwd_prompt = false,
                git_icons = false,
                actions = {
                    ['ctrl-g'] = false,
                },
            },

            grep = {
                git_icons = false,
                rg_glob = true,
                actions = {
                    ['ctrl-g'] = false,
                },
                hidden = true,
            },

            old_files = {
                include_current_session = true,
            },

            registers = {
                winopts = {
                    preview = {
                        vertical = 'up:0',
                    },
                },
            },

            lsp = {
                -- directly jump to the location when there is only one result
                jump1 = true,
                jump1_action = actions.file_edit,
                -- for lsp references ignore current reference
                ignore_current_line = true,
            },

            diagnostics = {
                winopts = {
                    preview = {
                        vertical = 'up:50%',
                    },
                },
                fzf_opts = {
                    -- concat the source location and the diagnostics into
                    -- a single line.
                    ['--no-multi-line'] = true,
                },
            },
        }

        require('fzf-lua').register_ui_select {
            winopts = {
                height = 15,
                width = 0.6,
                preview = {
                    vertical = 'down:15,border-top',
                    hidden = 'hidden',
                },
            },
        }
    end)

    M.setup = setup_fzf

    local function fzf_map(mode, lhs, cmd, desc)
        vim.keymap.set(mode, lhs, function()
            setup_fzf()
            vim.cmd(cmd)
        end, { desc = desc })
    end

    ---@diagnostic disable-next-line: duplicate-set-field
    vim.ui.select = function(...)
        setup_fzf()
        return vim.ui.select(...)
    end

    fzf_map('n', '<Leader>ff', 'FzfLua files', 'Fzf Files')
    fzf_map(
        'n',
        '<Leader>fF',
        [[FzfLua files cmd=rg\ --files\ --color\ never\ --hidden\ --no-ignore\ --iglob\ !.git]],
        'Fzf Files No ignore'
    )
    fzf_map('n', '<Leader>fG', 'FzfLua grep', 'Fzf Grep')
    fzf_map('n', '<Leader>fg', 'FzfLua live_grep', 'Fzf Live Grep')
    fzf_map('n', '<Leader>fb', 'FzfLua buffers', 'Fzf buffers')
    fzf_map('n', '<Leader>fh', 'FzfLua helptags', 'Fzf helptags')
    fzf_map('n', '<Leader>fk', 'FzfLua keymaps', 'Fzf keymaps')

    fzf_map('n', '<Leader>fc', 'FzfLua commands', 'Fzf commands')
    fzf_map('n', '<Leader>fC', 'FzfLua command_history', 'Fzf commands history')

    fzf_map('n', '<leader>fs', 'FzfLua lsp_document_symbols', 'lsp doc symbol')
    fzf_map('n', '<leader>fw', 'FzfLua lsp_workspace_symbols cwd_only=true', 'lsp workspace symbol')
    fzf_map('n', '<leader>fr', 'FzfLua registers', 'Fzf registers')
    fzf_map('n', '<leader>fj', 'FzfLua jumplist', 'Fzf jumplist')
    fzf_map('n', '<leader>fo', 'FzfLua oldfiles', 'Fzf oldfilels')
    fzf_map('n', '<leader>fT', 'FzfLua treesitter', 'Fzf treesitter')
    fzf_map('n', '<leader>ft', 'FzfLua tags', 'Fzf tags')
    fzf_map('n', '<leader>fm', 'FzfLua marks', 'Fzf marks')
    fzf_map('n', '<leader>fu', 'FzfLua undotree', 'Fzf undotree')

    fzf_map('n', '<leader>fe', 'FzfLua builtin', 'Fzf extensions')

    fzf_map('n', '<leader>gml', 'FzfLua git_commits', 'Git Log')
    fzf_map('n', '<leader>gmb', 'FzfLua git_bcommits', 'Git Buffer Log')
    fzf_map('v', '<leader>gmb', 'FzfLua git_bcommits', 'Git Hunk Log')
end

return M
