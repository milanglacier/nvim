local pack = require 'pack'
local keymap = vim.api.nvim_set_keymap

local opts = { noremap = true }
local opts_desc = function(desc)
    return {
        noremap = true,
        desc = desc,
    }
end

-- telescope.nvim and extensions
local function load_telescope()
    pack.add {
        'https://github.com/nvim-telescope/telescope.nvim',
        'https://github.com/nvim-telescope/telescope-fzf-native.nvim',
        'https://github.com/nvim-telescope/telescope-ui-select.nvim',
        'https://github.com/nvim-telescope/telescope-dap.nvim',
    }

    pack.on_build('telescope-fzf-native.nvim', function(data)
        local res = vim.system({ 'make' }, { cwd = data.path }):wait()
        if res.code ~= 0 then
            vim.notify('Failed to build telescope-fzf-native.nvim:\n' .. (res.stderr or ''), vim.log.levels.ERROR)
        end
    end)

    keymap('n', '<leader>ff', '<cmd>Telescope find_files<cr>', opts)
    keymap('n', '<leader>fF', '<cmd>Telescope find_files no_ignore=true<cr>', opts)
    keymap('n', '<leader>fg', '<cmd>Telescope live_grep<cr>', opts)
    keymap('n', '<leader>fG', '<cmd>Telescope grep_string<cr>', opts)
    keymap('n', '<leader>fb', '<cmd>Telescope buffers<cr>', opts)
    keymap('n', '<leader>fh', '<cmd>Telescope help_tags<cr>', opts)
    keymap('n', '<leader>fk', '<cmd>Telescope keymaps show_plug=false<cr>', opts)

    keymap('n', '<leader>fc', '<cmd>Telescope commands<cr>', opts)
    keymap('n', '<leader>fC', '<cmd>Telescope command_history<cr>', opts)

    keymap('n', '<leader>fs', '<cmd>Telescope lsp_document_symbols<cr>', opts)
    keymap('n', '<leader>fw', '<cmd>Telescope lsp_dynamic_workspace_symbols<cr>', opts)
    keymap('n', '<leader>fr', '<cmd>Telescope registers<cr>', opts)
    keymap('n', '<leader>fj', '<cmd>Telescope jumplist<cr>', opts)
    keymap('n', '<leader>fo', '<cmd>Telescope oldfiles<cr>', opts)
    keymap('n', '<leader>fT', '<cmd>Telescope treesitter<cr>', opts)
    keymap('n', '<leader>ft', '<cmd>Telescope tags<cr>', opts)
    keymap('n', '<leader>fm', '<cmd>Telescope marks<cr>', opts)

    keymap('n', '<leader>fe', '<cmd>Telescope builtin include_extensions=true<cr>', opts_desc 'Telescope extensions')

    keymap('n', '<leader>gml', '<cmd>Telescope git_commits<cr>', opts_desc 'Git Log')
    keymap('n', '<leader>gmb', '<cmd>Telescope git_bcommits<cr>', opts_desc 'Git Buffer Log')
    keymap('v', '<leader>gmb', ':<C-U>Telescope git_bcommits_range<cr>', opts_desc 'Git Hunk Log')

    pack.config('telescope.nvim', function()
        pack.load {
            'telescope-fzf-native.nvim',
            'telescope-ui-select.nvim',
            'telescope-dap.nvim',
        }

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

        if not pcall(require('telescope').load_extension, 'fzf') then
            vim.notify(
                'Failed to load telescope fzf extension, please install make and a C compiler.',
                vim.log.levels.ERROR
            )
        end

        require('telescope').load_extension 'projects'
        require('telescope').load_extension 'ui-select'
    end)

    pack.on_cmd('telescope.nvim', 'Telescope')
    pack.on_module('telescope.nvim', 'telescope')
end
load_telescope()
