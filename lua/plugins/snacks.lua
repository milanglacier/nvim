local pack = require 'pack'

-- snacks.nvim
local function load_snacks()
    -- FIXME:
    -- We are using our own fork instead of the original upstream
    -- (folke/snacks.nvim) because our PRs are still awaiting upstream
    -- approval. Until those are merged, we will continue using our fork. A
    -- GitHub Action is configured to perform a daily fast-forward merge
    -- with the upstream repository. This ensures that our fork remains
    -- consistently up to date.
    pack.add { { src = 'https://github.com/milanglacier/snacks.nvim', version = 'dev' } }

    pack.config('snacks.nvim', function()
        require('snacks').setup(Milanglacier.snacks.opts)
    end)

    pack.on_module('snacks.nvim', 'snacks')
end
load_snacks()
