local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup
local treesitter_highlight_group = augroup('MyTreesitterHighlight', {})
local keymap = vim.api.nvim_set_keymap

---@param base_set string[]
---@param subtract_set string[]
---@return string[]
---return the difference base_set - subtract_set
local function setdiff(base_set, subtract_set)
    return vim.tbl_filter(function(item)
        return not vim.tbl_contains(subtract_set, item)
    end, base_set)
end

TS_Parsers = {
    'r',
    'python',
    'cpp',
    'lua',
    'vim',
    'vimdoc',
    'yaml',
    'toml',
    'json',
    'html',
    'css',
    'javascript',
    'regex',
    'latex',
    'markdown',
    'markdown_inline',
    'go',
    'rust',
    'sql',
    'bash',
    'nix',
}

-- highlight
local disable_highlight = { 'sql', 'tex', 'latex', 'markdown_inline', 'regex', 'bash' }
TS_Parsers_Enabled_for_Highlight = setdiff(TS_Parsers, disable_highlight)
table.insert(TS_Parsers_Enabled_for_Highlight, 'quarto')
table.insert(TS_Parsers_Enabled_for_Highlight, 'rmd')
table.insert(TS_Parsers_Enabled_for_Highlight, 'sh')

-- indent
local disable_indent = { 'python', 'sql', 'tex', 'latex', 'markdown_inline', 'regex', 'bash' }
TS_Parsers_Enabled_for_Indent = setdiff(TS_Parsers, disable_indent)

-- fold
TS_Parsers_Enabled_for_Fold = {
    'python',
    'c',
    'cpp',
    'go',
    'html',
    'javascript',
    'json',
    'tex',
    'markdown',
    'lua',
    'query',
    'vim',
    'toml',
    'yaml',
}

local disable_textobj = { 'sql', 'tex', 'latex', 'markdown_inline', 'regex', 'bash', 'vimdoc' }
TS_Parsers_Enabled_for_Text_Objs = setdiff(TS_Parsers, disable_textobj)
table.insert(TS_Parsers_Enabled_for_Text_Objs, 'sh')

-- plugin: nvim-treesitter and nvim-treesitter-textobjects
do
    require('plugin_manager').build_hooks['nvim-treesitter'] = function()
        vim.cmd.packadd 'nvim-treesitter'
        require('nvim-treesitter').install(TS_Parsers):wait(300000)
        require('nvim-treesitter').update():wait(300000)
    end

    -- FIXME: Wait for rainbow-delimiters.nvim and vim-matchup to update their vim
    -- queries for the rewritten tree-sitter-vim parser (introduced in nvim-treesitter
    -- 734276cb) before updating nvim-treesitter, nvim-treesitter-context, and
    -- nvim-treesitter-textobjects.
    vim.pack.add({
        { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
        { src = 'https://github.com/nvim-treesitter/nvim-treesitter-textobjects', version = 'main' },
    }, { confirm = false })

    require('nvim-treesitter-textobjects').setup {
        select = {
            -- Automatically jump forward to textobj, similar to targets.vim
            lookahead = true,
            include_surrounding_whitespace = false,
        },
        move = {
            -- whether to set jumps in the jumplist
            set_jumps = true,
        },
    }

    local selectors = {
        ['af'] = '@function.outer',
        ['if'] = '@function.inner',
        ['ak'] = '@class.outer',
        ['ik'] = '@class.inner',
        ['al'] = '@loop.outer',
        ['il'] = '@loop.inner',
        ['ac'] = '@conditional.outer',
        ['ic'] = '@conditional.inner',
        ['ie'] = '@call.inner',
        ['ae'] = '@call.outer',
        ['aA'] = '@parameter.outer', -- mini.ai's regex based argument (`a`) one works better
        ['iA'] = '@parameter.inner',
    }

    local movers = {
        ['f'] = '@function.outer',
        ['k'] = '@class.outer',
        ['l'] = '@loop.outer',
        -- 'c' is left out on purpose: it also produces ]C and [C,
        -- which Nvim 0.13 uses to jump between multicursors.
    }

    autocmd('FileType', {
        pattern = TS_Parsers_Enabled_for_Text_Objs,
        group = augroup('MyTreesitterTextObjects', {}),
        desc = 'Enable treesitter textobjects',
        callback = function()
            for k, obj in pairs(selectors) do
                vim.keymap.set({ 'x', 'o' }, k, function()
                    require('nvim-treesitter-textobjects.select').select_textobject(obj, 'textobjects')
                end, {
                    desc = obj,
                    buffer = true,
                })
            end

            for k, obj in pairs(movers) do
                vim.keymap.set({ 'n', 'x', 'o' }, ']' .. k, function()
                    require('nvim-treesitter-textobjects.move').goto_next_start(obj, 'textobjects')
                end, {
                    desc = obj .. ' next start',
                    buffer = true,
                })

                vim.keymap.set({ 'n', 'x', 'o' }, '[' .. k, function()
                    require('nvim-treesitter-textobjects.move').goto_previous_start(obj, 'textobjects')
                end, {
                    desc = obj .. ' prev start',
                    buffer = true,
                })

                vim.keymap.set({ 'n', 'x', 'o' }, ']' .. k:upper(), function()
                    require('nvim-treesitter-textobjects.move').goto_next_end(obj, 'textobjects')
                end, {
                    desc = obj .. ' next End',
                    buffer = true,
                })

                vim.keymap.set({ 'n', 'x', 'o' }, '[' .. k:upper(), function()
                    require('nvim-treesitter-textobjects.move').goto_previous_end(obj, 'textobjects')
                end, {
                    desc = obj .. ' prev End',
                    buffer = true,
                })
            end
        end,
    })

    if vim.fn.executable 'tree-sitter' == 0 then
        if not require('mason-registry').is_installed 'tree-sitter-cli' then
            vim.cmd [[MasonInstall tree-sitter-cli]]
        end
    end

    require('nvim-treesitter').setup {}

    vim.treesitter.language.register('markdown', { 'quarto', 'rmd' })

    autocmd('FileType', {
        pattern = TS_Parsers_Enabled_for_Highlight,
        group = treesitter_highlight_group,
        desc = 'Enable treesitter highlight',
        callback = function()
            vim.treesitter.start()
        end,
    })

    autocmd('FileType', {
        pattern = { 'quarto', 'rmd' },
        group = treesitter_highlight_group,
        desc = 'Enable regex highlight with treesitter',
        command = 'setlocal syntax=on',
    })

    autocmd('FileType', {
        pattern = TS_Parsers_Enabled_for_Fold,
        group = augroup('MyTreesitterFold', {}),
        desc = 'Use treesitter fold',
        command = 'setlocal foldmethod=expr foldexpr=v:lua.vim.treesitter.foldexpr()',
    })

    autocmd('FileType', {
        pattern = TS_Parsers_Enabled_for_Indent,
        group = augroup('MyTreesitterIndent', {}),
        desc = 'Enable treesitter indent',
        command = "setlocal indentexpr=v:lua.require'nvim-treesitter'.indentexpr()",
    })
end

-- plugin: rainbow-delimiters.nvim
do
    vim.g.rainbow_delimiters = {
        query = {
            latex = 'rainbow-blocks',
        },
    }

    vim.pack.add({ 'https://github.com/HiPhish/rainbow-delimiters.nvim' }, { confirm = false })
    require 'rainbow-delimiters'
end

-- plugin: nvim-treesitter-context
do
    vim.pack.add({ 'https://github.com/nvim-treesitter/nvim-treesitter-context' }, { confirm = false })
    require('treesitter-context').setup {
        enable = true,
    }
end

-- plugin: nvim-treehopper
do
    vim.pack.add({ 'https://github.com/mfussenegger/nvim-treehopper' }, { confirm = false })

    keymap('n', 'g<CR>', '<cmd>lua require("tsht").nodes()<CR>o<ESC>', {
        callback = function()
            require('tsht').nodes()
            -- in visual mode type `o` jumps to the other side of selection.
            -- And then type v to exit visual mode
            vim.cmd 'normal! ov'
        end,
        desc = 'jump to treesitter node start',
    })
    keymap('n', 'g<BS>', '', {
        callback = function()
            require('tsht').nodes()
            vim.cmd 'normal! v'
        end,
        desc = 'jump to treesitter node end',
    })
    keymap('v', '<CR>', ':<C-U>lua require("tsht").nodes()<CR>', {
        desc = 'treesitter nodes',
    })
    keymap('o', '<CR>', '', {
        callback = function()
            require('tsht').nodes()
        end,
        desc = 'treesitter nodes',
    })
end
