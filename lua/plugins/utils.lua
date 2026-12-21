local keymap = vim.api.nvim_set_keymap

-- Shared Lua libraries
local function load_shared_libs()
    vim.pack.add({
        'https://github.com/nvim-lua/plenary.nvim',
        'https://github.com/MunifTanjim/nui.nvim',
        'https://github.com/kyazdani42/nvim-web-devicons',
    }, { confirm = false })

    require('nvim-web-devicons').setup {}
end
load_shared_libs()

-- project.nvim
local function load_project()
    vim.pack.add({ 'https://github.com/ahmedkhalf/project.nvim' }, { confirm = false })

    keymap('n', '<Leader>fp', '<cmd>FF projects<CR>', { noremap = true })

    require('project_nvim').setup {
        detection_methods = { 'pattern' },
        -- Only version control markers count as a project root. Build
        -- files such as Makefile or package.json are left out so that
        -- a subpackage inside a monorepo does not become its own root.
        patterns = { '.git', '.hg', '.svn', '.jj', '.bzr', '_darcs' },
        show_hidden = true,
    }
end
load_project()

-- neo-tree.nvim
local function load_neo_tree()
    vim.pack.add({ 'https://github.com/nvim-neo-tree/neo-tree.nvim' }, { confirm = false })

    keymap('n', '<leader>ef', '<cmd>Neotree toggle filesystem reveal<cr>', { desc = 'Explorer File' })
    keymap('n', '<leader>eg', '<cmd>Neotree toggle git_status reveal<cr>', { desc = 'Explorer Git' })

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
end
load_neo_tree()

-- winshift.nvim
local function load_winshift()
    vim.pack.add({ 'https://github.com/sindrets/winshift.nvim' }, { confirm = false })

    keymap('n', '<Leader>wm', '<cmd>WinShift<CR>', { noremap = true, silent = true })

    require('winshift').setup {}
end
load_winshift()
