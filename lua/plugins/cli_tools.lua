local pack = require 'pack'
local keymap = vim.api.nvim_set_keymap
local autocmd = vim.api.nvim_create_autocmd
local my_augroup = require('conf.builtin_extend').my_augroup
local bufmap = vim.api.nvim_buf_set_keymap

-- mason.nvim: an installer for a bunch of CLI tools (e.g. LSP, linters)
local function load_mason()
    pack.add { 'https://github.com/mason-org/mason.nvim' }

    pack.config('mason.nvim', function()
        require('mason').setup()
    end)

    pack.on_cmd('mason.nvim', { 'Mason', 'MasonInstall', 'MasonUpdate', 'MasonUninstall' })
    pack.on_module('mason.nvim', { 'mason', 'mason-registry' })
end
load_mason()

-- jupytext.nvim
local function load_jupytext()
    -- FIXME:
    -- 1. We are using our own fork instead of the original upstream
    -- (goerz/jupytext.nvim) because our PRs are still awaiting upstream
    -- approval. Until those are merged, we will continue using our fork. A
    -- GitHub Action is configured to perform a daily fast-forward merge
    -- with the upstream repository. This ensures that our fork remains
    -- consistently up to date.
    pack.add { { src = 'https://github.com/milanglacier/jupytext.nvim', version = 'dev' } }

    pack.config('jupytext.nvim', function()
        local jupytext = require 'jupytext'
        jupytext.setup {
            format = 'py:percent',
            -- fall back to python when the notebook has no kernelspec
            -- language to detect the filetype from
            filetype = function(...)
                local ft = jupytext.get_filetype(...)
                if ft == nil or ft == '' then
                    return 'python'
                end
                return ft
            end,
            -- prevent jupytext.nvim create too many autocmds in non-ipynb
            -- file which is too intrusive
            autosync = false,
        }
    end)

    if vim.fn.argc(-1) > 0 then
        -- load jupytext early when opening a file from the cmdline
        pack.load 'jupytext.nvim'
    else
        pack.on_event('jupytext.nvim', { 'VeryLazy', 'LazyFile' })
    end
end
load_jupytext()

-- yarepl.nvim
local function load_yarepl()
    pack.add { 'https://github.com/milanglacier/yarepl.nvim' }

    ----- Set Aichat Keymap ------
    keymap('n', '<Leader>cs', '<Plug>(yarepl-start-aichat)', {
        desc = 'Start an Aichat REPL',
    })
    keymap('n', '<Leader>cf', '<Plug>(yarepl-focus-aichat)', {
        desc = 'Focus on Aichat REPL',
    })
    keymap('n', '<Leader>ch', '<Plug>(yarepl-hide-aichat)', {
        desc = 'Hide Aichat REPL',
    })
    keymap('v', '<Leader>cr', '<Plug>(yarepl-source-visual-aichat)', {
        desc = 'Source visual region to Aichat',
    })
    keymap('v', '<Leader>cR', '<Plug>(yarepl-send-visual-aichat)', {
        desc = 'Send visual region to Aichat',
    })
    keymap('n', '<Leader>crr', '<Plug>(yarepl-send-line-aichat)', {
        desc = 'Send line to Aichat',
    })
    keymap('n', '<Leader>cr', '<Plug>(yarepl-source-operator-aichat)', {
        desc = 'Source Operator to Aichat',
    })
    keymap('n', '<Leader>cR', '<Plug>(yarepl-send-operator-aichat)', {
        desc = 'Send Operator to Aichat',
    })
    keymap('n', '<Leader>ce', '<Plug>(yarepl-exec-aichat)', {
        desc = 'Execute command in aichat',
    })
    keymap('n', '<Leader>cq', '<Plug>(yarepl-close-aichat)', {
        desc = 'Quit Aichat',
    })
    keymap('n', '<Leader>cc', '<CMD>Yarepl cleanup<CR>', {
        desc = 'Clear aichat REPLs.',
    })

    ----- Set codex Keymap ------
    keymap('n', '<Leader>zs', '<Plug>(yarepl-start-codex)', {
        desc = 'Start an codex REPL',
    })
    keymap('n', '<Leader>zf', '<Plug>(yarepl-focus-codex)', {
        desc = 'Focus on codex REPL',
    })
    keymap('n', '<Leader>zh', '<Plug>(yarepl-hide-codex)', {
        desc = 'Hide codex REPL',
    })
    keymap('v', '<Leader>zr', '<Plug>(yarepl-send-visual-codex)', {
        desc = 'Send visual region to codex',
    })
    keymap('n', '<Leader>zrr', '<Plug>(yarepl-send-line-codex)', {
        desc = 'Send lines to codex',
    })
    keymap('n', '<Leader>zr', '<Plug>(yarepl-send-operator-codex)', {
        desc = 'Send Operator to codex',
    })
    keymap('n', '<Leader>ze', '<Plug>(yarepl-codex-exec)', {
        desc = 'Execute command in codex',
    })
    keymap('n', '<Leader>zg', '<Plug>(yarepl-codex-send-open-editor)', {
        desc = 'Open Editor in codex',
    })
    keymap('n', '<Leader>z<space>', '<cmd>checktime<cr>', {
        desc = 'sync file changes by codex to nvim buffer',
    })

    ----- Set pi Keymap -----
    keymap('n', '<Leader>as', '<Plug>(yarepl-start-pi)', { desc = 'Start pi' })
    keymap('n', '<Leader>af', '<Plug>(yarepl-focus-pi)', { desc = 'Focus pi' })
    keymap('n', '<Leader>ah', '<Plug>(yarepl-hide-pi)', { desc = 'Hide pi' })
    keymap('v', '<Leader>ar', '<Plug>(yarepl-send-visual-pi)', { desc = 'Send visual to pi' })
    keymap('n', '<Leader>arr', '<Plug>(yarepl-send-line-pi)', { desc = 'Send line to pi' })
    keymap('n', '<Leader>ar', '<Plug>(yarepl-send-operator-pi)', { desc = 'Send operator to pi' })
    keymap('n', '<Leader>ae', '<Plug>(yarepl-pi-exec)', { desc = 'Exec in pi' })
    keymap('n', '<Leader>ag', '<Plug>(yarepl-pi-send-open-editor)', { desc = 'Open editor' })

    ----- Set Shell Keymap ------
    keymap('n', '<Leader>ot', '<Plug>(yarepl-start-shell)', {
        desc = 'Start or focus a shell',
    })
    keymap('n', '<Leader>t1', '<Plug>(yarepl-focus-shell)', {
        desc = 'Focus on shell',
    })
    keymap('n', '<Leader>t0', '<Plug>(yarepl-hide-shell)', {
        desc = 'Hide shell REPL',
    })

    ----- Set Filetype Specific keymap -----
    local ft_to_repl = {
        r = 'radian',
        R = 'radian',
        python = 'ipython',
        sh = 'bash',
    }

    autocmd('FileType', {
        pattern = { 'quarto', 'markdown', 'rmd', 'python', 'sh', 'REPL', 'r' },
        group = my_augroup,
        desc = 'set up REPL keymap',
        callback = function()
            local repl = ft_to_repl[vim.bo.filetype]
            repl = repl and ('-' .. repl) or ''

            bufmap(0, 'n', '<LocalLeader>rs', string.format('<Plug>(yarepl-start%s)', repl), {
                desc = 'Start an REPL',
            })
            bufmap(0, 'n', '<LocalLeader>rf', string.format('<Plug>(yarepl-focus%s)', repl), {
                desc = 'Focus on REPL',
            })
            bufmap(0, 'n', '<LocalLeader>rh', string.format('<Plug>(yarepl-hide%s)', repl), {
                desc = 'Hide REPL',
            })
            bufmap(0, 'v', '<LocalLeader>s', string.format('<Plug>(yarepl-source-visual%s)', repl), {
                desc = 'Source visual region to REPL',
            })
            bufmap(0, 'v', '<LocalLeader>S', string.format('<Plug>(yarepl-send-visual%s)', repl), {
                desc = 'Send visual region to REPL',
            })
            bufmap(0, 'n', '<LocalLeader>ss', string.format('<Plug>(yarepl-send-line%s)', repl), {
                desc = 'Send line to REPL',
            })
            bufmap(0, 'n', '<LocalLeader>s', string.format('<Plug>(yarepl-source-operator%s)', repl), {
                desc = 'Source Operator to REPL',
            })
            bufmap(0, 'n', '<LocalLeader>S', string.format('<Plug>(yarepl-send-operator%s)', repl), {
                desc = 'Send Operator to REPL',
            })
            bufmap(0, 'n', '<LocalLeader>re', string.format('<Plug>(yarepl-exec%s)', repl), {
                desc = 'Execute command in REPL',
            })
            bufmap(0, 'n', '<LocalLeader>rq', string.format('<Plug>(yarepl-close%s)', repl), {
                desc = 'Quit REPL',
            })
            bufmap(0, 'n', '<LocalLeader>rc', '<CMD>Yarepl cleanup<CR>', {
                desc = 'Clear REPLs.',
            })
            bufmap(0, 'n', '<LocalLeader>rS', '<CMD>Yarepl swap<CR>', {
                desc = 'Swap REPLs.',
            })
            bufmap(0, 'n', '<LocalLeader>r?', '<Plug>(yarepl-start)', {
                desc = 'Start an REPL from available REPL metas',
            })
            bufmap(0, 'n', '<LocalLeader>ra', '<CMD>Yarepl attach_buffer<CR>', {
                desc = 'Attach current buffer to a REPL',
            })
            bufmap(0, 'n', '<LocalLeader>rd', '<CMD>Yarepl detach_buffer<CR>', {
                desc = 'Detach current buffer to any REPL',
            })

            local function send_a_code_chunk()
                local leader = vim.g.mapleader
                local localleader = vim.g.maplocalleader
                -- NOTE: in an expr mapping, <Leader> and <LocalLeader>
                -- cannot be translated. You must use their literal value
                -- in the returned string.

                if vim.bo.filetype == 'r' or vim.bo.filetype == 'python' then
                    return localleader .. 'si' .. leader .. 'c'
                elseif vim.bo.filetype == 'rmd' or vim.bo.filetype == 'quarto' or vim.bo.filetype == 'markdown' then
                    return localleader .. 'sic'
                end
            end

            bufmap(0, 'n', '<localleader>sc', '', {
                desc = 'send a code chunk',
                callback = send_a_code_chunk,
                expr = true,
            })
        end,
    })

    pack.config('yarepl.nvim', function()
        local yarepl = require 'yarepl'
        local codex = require 'yarepl.extensions.codex'
        local pi = require 'yarepl.extensions.pi'

        -- Set the $EDITOR env var to use `nvr` (neovim-remote). This
        -- ensures that external commands, such as Codex's <C-g> shortcut,
        -- open buffers back into the current Neovim instance instead of
        -- spawning a nested one.
        if vim.fn.executable 'nvr' == 1 then
            vim.env.EDITOR = 'nvr -cc tabnew --remote-wait'
        end

        yarepl.setup {
            source_command_hint = { enabled = true },
            metas = {
                codex = codex.create_codex_meta(),
                pi = pi.create_pi_meta(),
                python = false,
                R = false,
                radian = { cmd = 'R' },
                shell = {
                    cmd = vim.o.shell,
                    wincmd = function(bufnr, name)
                        local winid = vim.api.nvim_open_win(bufnr, true, {
                            -- Position the terminal window at the
                            -- bottom-right corner, relative to the
                            -- statusline.
                            relative = 'laststatus',
                            row = 0,
                            col = math.floor(vim.o.columns * 0.75),
                            width = math.floor(vim.o.columns * 0.5),
                            height = math.floor(vim.o.lines * 0.4),
                            style = 'minimal',
                            title = name,
                            border = 'rounded',
                            title_pos = 'center',
                        })
                        vim.wo[winid].winbar = '%t'
                    end,
                    formatter = 'bracketed_pasting',
                },
            },
        }

        require('yarepl.extensions.code_cell').register_text_objects {
            {
                key = 'c',
                start_pattern = '```.+',
                end_pattern = '^```$',
                ft = { 'rmd', 'quarto', 'markdown' },
                desc = 'markdown code cells',
            },
            {
                key = '<Leader>c',
                start_pattern = '^# ?%%%%.*',
                end_pattern = '^# ?%%%%.*',
                ft = { 'r', 'python' },
                desc = 'r/python code cells',
            },
            {
                key = 'm',
                start_pattern = '# COMMAND ---',
                end_pattern = '# COMMAND ---',
                ft = { 'r', 'python' },
                desc = 'databricks code cells',
            },
            {
                key = 'm',
                start_pattern = '-- COMMAND ---',
                end_pattern = '-- COMMAND ---',
                ft = { 'sql' },
                desc = 'databricks code cells',
            },
        }
    end)

    if vim.fn.argc(-1) > 0 then
        pack.load 'yarepl.nvim'
    else
        pack.on_event('yarepl.nvim', 'VeryLazy')
    end
    pack.on_module('yarepl.nvim', 'yarepl')
end
load_yarepl()

-- gitsigns.nvim
local function load_gitsigns()
    pack.add { 'https://github.com/lewis6991/gitsigns.nvim' }

    keymap('n', '<Leader>gp', '<cmd>Gitsigns preview_hunk<CR>', { desc = 'preview hunk' })
    keymap('n', '<Leader>gv', '<cmd>Gitsigns preview_hunk_inline<CR>', { desc = 'preview hunk as virtual text' })
    keymap('n', '<Leader>gB', '<cmd>Gitsigns blame<CR>', {})
    keymap('n', '<Leader>gb', '<cmd>Gitsigns blame_line<CR>', {})
    keymap('n', '<Leader>ga', '<cmd>Gitsigns<CR>', {})
    keymap('n', '<Leader>gr', '<cmd>Gitsigns reset_hunk<CR>', {})
    keymap('n', '<Leader>gs', '<cmd>Gitsigns stage_hunk<CR>', { desc = 'stage or unstage hunk' })
    keymap('v', '<Leader>gs', ':<C-U>Gitsigns stage_hunk<CR>', {})
    keymap('n', '<Leader>gq', '<cmd>Gitsigns setqflist<CR>', {})
    keymap('n', ']h', '', {
        desc = 'git next hunk',
        callback = function()
            if vim.wo.diff then
                vim.cmd 'normal! ]c'
            else
                -- go to the next staged/unstaged hunk
                ---@diagnostic disable-next-line: missing-fields
                require('gitsigns').nav_hunk('next', { target = 'all' })
            end
        end,
    })
    keymap('n', '[h', '', {
        desc = 'git prv hunk',
        callback = function()
            if vim.wo.diff then
                vim.cmd 'normal! [c'
            else
                ---@diagnostic disable-next-line: missing-fields
                require('gitsigns').nav_hunk('prev', { target = 'all' })
            end
        end,
    })

    -- text objects
    keymap('v', 'ih', '<esc><cmd>Gitsigns select_hunk<CR>', {})
    keymap('o', 'ih', ':<C-U>Gitsigns select_hunk<CR>', {})

    pack.config('gitsigns.nvim', function()
        require('gitsigns').setup { update_debounce = 200 }
    end)

    pack.on_event('gitsigns.nvim', 'LazyFile')
    pack.on_cmd('gitsigns.nvim', 'Gitsigns')
    pack.on_module('gitsigns.nvim', 'gitsigns')
end
load_gitsigns()

-- diffview.nvim
local function load_diffview()
    -- I don't use this plugin very often. I've thought about removing it,
    -- but it's still pretty useful, especially for showing side-by-side
    -- diffs in two panels. So, I decided to keep the plugin and its
    -- commands around, but I didn't set up any keymaps for it. This way,
    -- it's there when I need it, but it doesn't take up space in my
    -- regular key bindings.
    pack.add { 'https://github.com/sindrets/diffview.nvim' }
    pack.on_cmd('diffview.nvim', { 'DiffviewOpen', 'DiffviewFileHistory' })
end
load_diffview()

-- grug-far.nvim
local function load_grug_far()
    pack.add { 'https://github.com/MagicDuck/grug-far.nvim' }

    local function grugfar(mode, wincmd, current_word, current_file)
        return function()
            local caller
            if mode == 'n' then
                caller = 'open'
            else
                -- send control-u before calling the command
                -- This is required for visual mode
                vim.api.nvim_feedkeys('\27', 'nx', false)
                caller = 'with_visual_selection'
            end

            require('grug-far')[caller] {
                windowCreationCommand = wincmd,
                prefills = {
                    search = (mode == 'n' and current_word) and vim.fn.expand '<cword>' or nil,
                    paths = current_file and vim.fn.expand '%' or nil,
                },
            }
        end
    end

    for _, mode in ipairs { 'n', 'v' } do
        keymap(mode, '<Leader>/', '', {
            callback = grugfar(mode, 'tabnew', nil, nil),
            desc = 'Search and Replace',
        })
        keymap(mode, '<Leader>ss', '', {
            callback = grugfar(mode, 'split', true, nil),
            desc = 'hsplit: S/R selected words',
        })
        keymap(mode, '<Leader>sv', '', {
            callback = grugfar(mode, 'vsplit', true, nil),
            desc = 'vsplit: S/R selected words',
        })
        keymap(mode, '<Leader>st', '', {
            callback = grugfar(mode, 'tabnew', true, nil),
            desc = 'tabnew: S/R of selected words',
        })
        keymap(mode, '<Leader>sf', '', {
            callback = grugfar(mode, 'vsplit', true, true),
            desc = 'vsplit: S/R selected words in current file',
        })
    end

    pack.config('grug-far.nvim', function()
        require('grug-far').setup { startInInsertMode = false }
    end)

    pack.on_module('grug-far.nvim', 'grug-far')
end
load_grug_far()

-- vim-gutentags
local function load_vim_gutentags()
    pack.add { 'https://github.com/ludovicchabant/vim-gutentags' }

    vim.g.gutentags_add_ctrlp_root_markers = 0
    vim.g.gutentags_ctags_exclude = { '.*', '**/.*' }
    vim.g.gutentags_generate_on_new = 0
    vim.g.gutentags_generate_on_missing = 0
    vim.g.gutentags_ctags_tagfile = '.tags'
    vim.g.gutentags_ctags_extra_args = { [[--fields=*]], [[--languages=all]] }

    vim.filetype.add {
        pattern = {
            ['%.tags'] = 'tags',
        },
    }

    pack.on_event('vim-gutentags', 'VeryLazy')
end
load_vim_gutentags()
