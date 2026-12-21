-- snacks.nvim
local function load_snacks()
    -- FIXME:
    -- We are using our own fork instead of the original upstream
    -- (folke/snacks.nvim) because our PRs are still awaiting upstream
    -- approval. Until those are merged, we will continue using our fork. A
    -- GitHub Action is configured to perform a daily fast-forward merge
    -- with the upstream repository. This ensures that our fork remains
    -- consistently up to date.
    vim.pack.add({ { src = 'https://github.com/milanglacier/snacks.nvim', version = 'dev' } }, { confirm = false })

    require('snacks').setup(Milanglacier.snacks.opts)
end
load_snacks()
