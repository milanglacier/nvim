local pack = require 'pack'
local my_augroup = require('conf.builtin_extend').my_augroup
local autocmd = vim.api.nvim_create_autocmd
local keymap = vim.api.nvim_set_keymap

-- plugin: mini.nvim
do
    pack.add { 'https://github.com/nvim-mini/mini.nvim' }

    keymap('n', 'ys', '<Plug>(mini-surround-add)', {})
    keymap('n', 'yss', '^ys$', {})
    keymap('n', 'yS', 'ys$', {})
    keymap('x', 'S', '<Plug>(mini-surround-add)', {})
    keymap('n', 'cs', '<Plug>(mini-surround-replace)', {})
    keymap('n', 'ds', '<Plug>(mini-surround-delete)', {})
    keymap(
        'n',
        '<leader>m<space>',
        '<cmd>lua require("mini.trailspace").trim()<CR>',
        { desc = 'Remove Trailing Spaces' }
    )

    pack.config('mini.nvim', function()
        require('mini.pairs').setup {}

        require('mini.comment').setup {}

        require('mini.ai').setup {
            custom_textobjects = {
                -- See `echasnovski/mini.nvim #366`. Mini.ai handle quotes
                -- worse than vim's default.
                ['"'] = false,
                ["'"] = false,
            },
            mappings = {
                -- Next/last variants
                around_next = 'an',
                inside_next = 'in',
                around_last = 'aN',
                inside_last = 'iN',
                -- Move cursor to corresponding edge of `a` textobject
                goto_left = 'g(',
                goto_right = 'g)',
            },
            n_lines = 200,
        }

        require('mini.surround').setup {
            mappings = {
                add = '<Plug>(mini-surround-add)',
                delete = '<Plug>(mini-surround-delete)',
                find = '<Plug>(mini-surround-find)',
                find_left = '<Plug>(mini-surround-find_left)',
                highlight = '<Plug>(mini-surround-highlight)',
                replace = '<Plug>(mini-surround-replace)',
                -- Disable mini.nvim's extended mappings to prevent
                -- potential confusion.
                suffix_last = '',
                suffix_next = '',
            },
        }

        require('mini.move').setup {
            mappings = {
                line_left = '',
                line_right = '',
                line_down = '',
                line_up = '',
                -- don't enable block move in normal mode
            },
        }

        -- setup mini.git
        require('conf.vcs').mini_git_setup()
    end)

    pack.on_event('mini.nvim', 'LazyFile')
    pack.on_cmd('mini.nvim', 'Git')
    pack.on_module('mini.nvim', 'mini')
end

-- plugin: vim-sneak
do
    pack.add { 'https://github.com/justinmk/vim-sneak' }

    vim.g['sneak#label'] = 1
    vim.g['sneak#use_ic_scs'] = 1

    keymap('', 'f', '<Plug>Sneak_f', {})
    keymap('', 'F', '<Plug>Sneak_F', {})
    keymap('', 't', '<Plug>Sneak_t', {})
    keymap('', 'T', '<Plug>Sneak_T', {})

    pack.on_event('vim-sneak', 'VeryLazy')
end

-- plugin: vim-easy-align
do
    pack.add { 'https://github.com/junegunn/vim-easy-align' }

    keymap('x', 'ga', '<Plug>(EasyAlign)', {})
    keymap('n', 'ga', '<Plug>(EasyAlign)', {})

    pack.on_event('vim-easy-align', 'VeryLazy')
end

-- plugin: vim-repeat
do
    pack.add { 'https://github.com/tpope/vim-repeat' }
    pack.on_event('vim-repeat', 'VeryLazy')
end

-- plugin: vim-indent-object
do
    pack.add { 'https://github.com/michaeljsmith/vim-indent-object' }
    pack.on_event('vim-indent-object', 'VeryLazy')
end

-- plugin: dsf.vim
do
    pack.add { 'https://github.com/AndrewRadev/dsf.vim' }

    autocmd('FileType', {
        group = my_augroup,
        pattern = { 'rmd', 'quarto' },
        callback = function()
            local bufmap = vim.api.nvim_buf_set_keymap
            bufmap(0, 'o', 'ae', '<Plug>DsfTextObjectA', { silent = true })
            bufmap(0, 'o', 'ie', '<Plug>DsfTextObjectI', { silent = true })
            bufmap(0, 'x', 'ae', '<Plug>DsfTextObjectA', { silent = true })
            bufmap(0, 'x', 'ie', '<Plug>DsfTextObjectI', { silent = true })
        end,
        desc = 'set ae/ie keymaps from dsf.vim for rmd.',
    })

    vim.g.dsf_no_mappings = 1

    keymap('n', 'dsf', '<Plug>DsfDelete', { silent = true })
    keymap('n', 'csf', '<Plug>DsfChange', { silent = true })
    keymap('n', 'dsnf', '<Plug>DsfNextDelete', { silent = true })
    keymap('n', 'csnf', '<Plug>DsfNextChange', { silent = true })

    pack.on_event('dsf.vim', 'VeryLazy')
end

-- plugin: substitute.nvim
do
    pack.add { 'https://github.com/gbprod/substitute.nvim' }

    keymap('n', 'gs', "<cmd>lua require('substitute').operator()<cr>", { noremap = true })
    keymap('n', 'gss', "<cmd>lua require('substitute').line()<cr>", { noremap = true })
    keymap('n', 'gS', "<cmd>lua require('substitute').eol()<cr>", { noremap = true })
    keymap('x', 'gs', "<cmd>lua require('substitute').visual()<cr>", { noremap = true })

    pack.config('substitute.nvim', function()
        require('substitute').setup {}
    end)

    pack.on_module('substitute.nvim', 'substitute')
end

-- plugin: vim-matchup
do
    pack.add { 'https://github.com/andymass/vim-matchup' }

    -- disable builtin keymaps
    vim.g.matchup_mappings_enabled = 0
    vim.keymap.set({ 'n', 'x', 'o' }, '%', '<plug>(matchup-%)', { noremap = false })

    vim.keymap.set({ 'x', 'o' }, 'a%', '<plug>(matchup-a%)', { noremap = false })
    vim.keymap.set({ 'x', 'o' }, 'i%', '<plug>(matchup-i%)', { noremap = false })

    pack.on_event('vim-matchup', 'LazyFile')
end

-- plugin: vim-exchange
do
    pack.add { 'https://github.com/tommcdo/vim-exchange' }
    pack.on_event('vim-exchange', 'VeryLazy')
end

-- plugin: vim-textobj-user
do
    pack.add {
        'https://github.com/kana/vim-textobj-user',
        'https://github.com/D4KU/vim-textobj-chainmember',
        'https://github.com/thinca/vim-textobj-between',
    }

    vim.g.textobj_between_no_default_key_mappings = 1
    vim.g.textobj_chainmember_no_default_key_mappings = 1

    keymap('x', 'ab', '<Plug>(textobj-between-a)', {})
    keymap('o', 'ab', '<Plug>(textobj-between-a)', {})
    keymap('x', 'ib', '<Plug>(textobj-between-i)', {})
    keymap('o', 'ib', '<Plug>(textobj-between-i)', {})

    keymap('o', 'a.', '<Plug>(textobj-chainmember-a)', {})
    keymap('o', 'i.', '<Plug>(textobj-chainmember-i)', {})
    keymap('x', 'a.', '<Plug>(textobj-chainmember-a)', {})
    keymap('x', 'i.', '<Plug>(textobj-chainmember-i)', {})

    pack.config('vim-textobj-user', function()
        pack.load { 'vim-textobj-chainmember', 'vim-textobj-between' }
    end)

    pack.on_event('vim-textobj-user', 'VeryLazy')
end

-- plugin: dial.nvim
do
    pack.add { 'https://github.com/monaqa/dial.nvim' }

    vim.keymap.set('n', '<C-a>', function()
        require('dial.map').manipulate('increment', 'normal')
    end, { desc = 'increment' })
    vim.keymap.set('n', '<C-x>', function()
        require('dial.map').manipulate('decrement', 'normal')
    end, { desc = 'decrement' })
    vim.keymap.set('x', '<C-a>', function()
        require('dial.map').manipulate('increment', 'visual')
    end, { desc = 'increment' })
    vim.keymap.set('x', '<C-x>', function()
        require('dial.map').manipulate('decrement', 'visual')
    end, { desc = 'decrement' })
    vim.keymap.set('x', 'g<C-a>', function()
        require('dial.map').manipulate('increment', 'gvisual')
    end, { desc = 'ordered increment' })
    vim.keymap.set('x', 'g<C-x>', function()
        require('dial.map').manipulate('decrement', 'gvisual')
    end, { desc = 'ordered decrement' })

    pack.config('dial.nvim', function()
        local augend = require 'dial.augend'
        local universal = {
            augend.integer.alias.decimal_int, -- nonnegative decimal number (0, 1, 2, 3, ...)
            augend.integer.alias.hex, -- nonnegative hex number  (0x01, 0x1a1f, etc.)
            augend.date.alias['%Y-%m-%d'], -- date (2022/02/19, etc.)
            augend.date.alias['%m/%d/%Y'], -- date (02/19/2022, etc.)
            augend.date.alias['%Y年%-m月%-d日'],
            augend.date.alias['%H:%M'],
            augend.date.alias['%H:%M:%S'],
            augend.constant.alias.bool, -- boolean value (true <-> false)
            augend.constant.new { elements = { 'and', 'or' } },
            augend.constant.new { elements = { 'True', 'False' } },
            augend.constant.new { elements = { 'TRUE', 'FALSE' } },
            augend.constant.new { elements = { '&&', '||' }, word = false },
            augend.constant.new { elements = { '&', '|' }, word = false },
            augend.date.new {
                pattern = '%Y-%m-%d %H:%M',
                default_kind = 'sec',
            },
        }
        require('dial.config').augends:register_group {
            default = universal,
        }
    end)

    pack.on_module('dial.nvim', 'dial')
end

-- plugin: nvim-colorizer.lua
do
    pack.add { 'https://github.com/catgoose/nvim-colorizer.lua' }

    pack.config('nvim-colorizer.lua', function()
        require('colorizer').setup {
            enable_short_hex = false,
            enable_named_colors = false,
        }
    end)

    pack.on_event('nvim-colorizer.lua', 'LazyFile')
end

-- plugin: todo-comments.nvim
do
    pack.add { 'https://github.com/folke/todo-comments.nvim' }

    pack.config('todo-comments.nvim', function()
        -- don't show icons at status column
        require('todo-comments').setup { signs = false }
    end)

    pack.on_event('todo-comments.nvim', 'LazyFile')
end
