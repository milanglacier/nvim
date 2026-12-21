local pack = require 'pack'
local keymap = vim.api.nvim_set_keymap

-- plenary.nvim
local function load_plenary()
    pack.add { 'https://github.com/nvim-lua/plenary.nvim' }
    pack.on_module('plenary.nvim', 'plenary')
end
load_plenary()

-- nui.nvim
local function load_nui()
    pack.add { 'https://github.com/MunifTanjim/nui.nvim' }
    pack.on_module('nui.nvim', 'nui')
end
load_nui()

-- project.nvim
local function load_project()
    pack.add { 'https://github.com/ahmedkhalf/project.nvim' }

    keymap('n', '<Leader>fp', '<cmd>FF projects<CR>', { noremap = true })

    pack.config('project.nvim', function()
        require('project_nvim').setup {
            detection_methods = { 'pattern' },
            -- Only version control markers count as a project root. Build
            -- files such as Makefile or package.json are left out so that
            -- a subpackage inside a monorepo does not become its own root.
            patterns = { '.git', '.hg', '.svn', '.jj', '.bzr', '_darcs' },
            show_hidden = true,
        }
    end)

    pack.load 'project.nvim'
end
load_project()

-- neo-tree.nvim
local function load_neo_tree()
    pack.add { 'https://github.com/nvim-neo-tree/neo-tree.nvim' }

    keymap('n', '<leader>ef', '<cmd>Neotree toggle filesystem reveal<cr>', { desc = 'Explorer File' })
    keymap('n', '<leader>eg', '<cmd>Neotree toggle git_status reveal<cr>', { desc = 'Explorer Git' })

    pack.config('neo-tree.nvim', function()
        require('neo-tree').setup {
            open_files_do_not_replace_types = { 'terminal', 'Trouble', 'trouble', 'qf', 'Outline' },
            filesystem = {
                -- don't let neotree change the cwd when neotree switch to
                -- another directory.
                bind_to_cwd = false,
                use_libuv_file_watcher = true,
                follow_current_file = { enabled = true },
                hijack_netrw_behavior = 'open_current',
                filtered_items = {
                    hide_dotfiles = false,
                    hide_gitignored = false,
                    never_show = {
                        '.DS_Store',
                    },
                },
            },
            window = {
                mappings = {
                    ['l'] = 'open',
                    ['h'] = 'close_node',
                    ['<space>'] = 'none',
                },
            },
        }
    end)

    if vim.fn.argc(-1) > 0 then
        -- load on start when opening a directory from the cmdline
        pack.load 'neo-tree.nvim'
    else
        pack.on_cmd('neo-tree.nvim', 'Neotree')
    end
end
load_neo_tree()

-- winshift.nvim
local function load_winshift()
    pack.add { 'https://github.com/sindrets/winshift.nvim' }

    keymap('n', '<Leader>wm', '<cmd>WinShift<CR>', { noremap = true, silent = true })

    pack.config('winshift.nvim', function()
        require('winshift').setup {}
    end)

    pack.on_cmd('winshift.nvim', 'WinShift')
end
load_winshift()
