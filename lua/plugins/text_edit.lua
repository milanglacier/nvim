local augroup = vim.api.nvim_create_augroup
local autocmd = vim.api.nvim_create_autocmd
local keymap = vim.api.nvim_set_keymap
local pm = require 'plugin_manager'

-- plugin: mini.nvim
do
    vim.pack.add({ 'https://github.com/nvim-mini/mini.nvim' }, { confirm = false })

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

    pm.on_event('InsertEnter', function()
        require('mini.pairs').setup {}
    end, { desc = 'Set up mini.pairs' })

    require('mini.comment').setup {}

    require('mini.ai').setup {
        custom_textobjects = {
            -- See `echasnovski/mini.nvim #366`. Mini.ai handle quotes
            -- worse than vim's default.
            ['"'] = false,
            ["'"] = false,
        },
        mappings = {
            -- Neovim maps `an`/`in` to tree-sitter incremental selection and
            -- `al`/`il` to line text objects. Mini.ai's defaults override
            -- these, so use alternate prefixes for its next/last variants.
            around_next = 'aN',
            inside_next = 'iN',
            around_last = 'aP',
            inside_last = 'iP',
            -- Move cursor to corresponding edge of `a` textobject
            goto_left = 'g(',
            goto_right = 'g)',
        },
        n_lines = 200,
    }

    pm.on_event({ 'BufReadPre', 'BufNewFile', 'InsertEnter' }, function()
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
    end, { desc = 'Set up mini.surround' })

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
    require('ext.vcs').mini_git_setup()
end

-- plugin: vim-sneak
do
    vim.g['sneak#label'] = 1
    vim.g['sneak#use_ic_scs'] = 1

    vim.pack.add({ 'https://github.com/justinmk/vim-sneak' }, { confirm = false })

    keymap('', 'f', '<Plug>Sneak_f', {})
    keymap('', 'F', '<Plug>Sneak_F', {})
    keymap('', 't', '<Plug>Sneak_t', {})
    keymap('', 'T', '<Plug>Sneak_T', {})
end

-- plugin: vim-easy-align
do
    vim.pack.add({ 'https://github.com/junegunn/vim-easy-align' }, { confirm = false })

    keymap('x', 'ga', '<Plug>(EasyAlign)', {})
    keymap('n', 'ga', '<Plug>(EasyAlign)', {})
end

-- plugin: vim-repeat
do
    vim.pack.add({ 'https://github.com/tpope/vim-repeat' }, { confirm = false })
end

-- plugin: vim-indent-object
do
    vim.pack.add({ 'https://github.com/michaeljsmith/vim-indent-object' }, { confirm = false })
end

-- plugin: dsf.vim
do
    vim.g.dsf_no_mappings = 1

    vim.pack.add({ 'https://github.com/AndrewRadev/dsf.vim' }, { confirm = false })

    autocmd('FileType', {
        group = augroup('MyDsfTextObjects', {}),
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

    keymap('n', 'dsf', '<Plug>DsfDelete', { silent = true })
    keymap('n', 'csf', '<Plug>DsfChange', { silent = true })
    keymap('n', 'dsnf', '<Plug>DsfNextDelete', { silent = true })
    keymap('n', 'csnf', '<Plug>DsfNextChange', { silent = true })
end

-- plugin: substitute.nvim
do
    vim.pack.add({ 'https://github.com/gbprod/substitute.nvim' }, { confirm = false })

    keymap('n', 'gs', "<cmd>lua require('substitute').operator()<cr>", { noremap = true })
    keymap('n', 'gss', "<cmd>lua require('substitute').line()<cr>", { noremap = true })
    keymap('n', 'gS', "<cmd>lua require('substitute').eol()<cr>", { noremap = true })
    keymap('x', 'gs', "<cmd>lua require('substitute').visual()<cr>", { noremap = true })

    require('substitute').setup {}
end

-- plugin: vim-matchup
do
    -- disable builtin keymaps
    vim.g.matchup_mappings_enabled = 0

    vim.pack.add({ 'https://github.com/andymass/vim-matchup' }, { confirm = false })

    vim.keymap.set({ 'n', 'x', 'o' }, '%', '<plug>(matchup-%)', { noremap = false })
    vim.keymap.set({ 'x', 'o' }, 'a%', '<plug>(matchup-a%)', { noremap = false })
    vim.keymap.set({ 'x', 'o' }, 'i%', '<plug>(matchup-i%)', { noremap = false })
end

-- plugin: vim-exchange
do
    vim.pack.add({ 'https://github.com/tommcdo/vim-exchange' }, { confirm = false })
end

-- plugin: vim-textobj-user
do
    vim.g.textobj_between_no_default_key_mappings = 1
    vim.g.textobj_chainmember_no_default_key_mappings = 1

    vim.pack.add({
        'https://github.com/kana/vim-textobj-user',
        'https://github.com/D4KU/vim-textobj-chainmember',
        'https://github.com/thinca/vim-textobj-between',
    }, { confirm = false })

    keymap('x', 'ab', '<Plug>(textobj-between-a)', {})
    keymap('o', 'ab', '<Plug>(textobj-between-a)', {})
    keymap('x', 'ib', '<Plug>(textobj-between-i)', {})
    keymap('o', 'ib', '<Plug>(textobj-between-i)', {})

    keymap('o', 'a.', '<Plug>(textobj-chainmember-a)', {})
    keymap('o', 'i.', '<Plug>(textobj-chainmember-i)', {})
    keymap('x', 'a.', '<Plug>(textobj-chainmember-a)', {})
    keymap('x', 'i.', '<Plug>(textobj-chainmember-i)', {})
end

-- plugin: dial.nvim
do
    -- Skip plugin/dial.lua at startup because it eagerly requires dial.map.
    vim.pack.add({ 'https://github.com/monaqa/dial.nvim' }, {
        confirm = false,
        load = function() end,
    })

    local setup_dial = pm.run_once(function()
        vim.cmd.packadd 'dial.nvim'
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

    local function manipulate(direction, mode)
        return function()
            setup_dial()
            require('dial.map').manipulate(direction, mode)
        end
    end

    vim.keymap.set('n', '<C-a>', manipulate('increment', 'normal'), { desc = 'increment' })
    vim.keymap.set('n', '<C-x>', manipulate('decrement', 'normal'), { desc = 'decrement' })
    vim.keymap.set('x', '<C-a>', manipulate('increment', 'visual'), { desc = 'increment' })
    vim.keymap.set('x', '<C-x>', manipulate('decrement', 'visual'), { desc = 'decrement' })
    vim.keymap.set('x', 'g<C-a>', manipulate('increment', 'gvisual'), { desc = 'ordered increment' })
    vim.keymap.set('x', 'g<C-x>', manipulate('decrement', 'gvisual'), { desc = 'ordered decrement' })
end

-- plugin: nvim-colorizer.lua
do
    vim.pack.add({ 'https://github.com/catgoose/nvim-colorizer.lua' }, { confirm = false })

    pm.on_event({ 'BufReadPre', 'BufNewFile' }, function()
        require('colorizer').setup {
            enable_short_hex = false,
            enable_named_colors = false,
        }
    end, { desc = 'Set up nvim-colorizer' })
end

-- plugin: todo-comments.nvim
do
    vim.pack.add({ 'https://github.com/folke/todo-comments.nvim' }, { confirm = false })

    -- don't show icons at status column
    require('todo-comments').setup { signs = false }
end
