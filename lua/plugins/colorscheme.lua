local pack = require 'pack'
local my_augroup = require('conf.builtin_extend').my_augroup

pack.add {
    'https://github.com/EdenEast/nightfox.nvim',
    { src = 'https://github.com/rose-pine/neovim', name = 'rose-pine' },
    { src = 'https://github.com/folke/tokyonight.nvim', version = 'main' },
    'https://github.com/sainnhe/everforest',
    'https://github.com/rebelot/kanagawa.nvim',
    { src = 'https://github.com/catppuccin/nvim', name = 'catppuccin' },
    'https://github.com/milanglacier/eink.nvim',
}

local colorscheme_patterns = {
    { '^%a+fox$', 'nightfox.nvim' },
    { '^rose%-pine', 'rose-pine' },
    { '^tokyonight', 'tokyonight.nvim' },
    { '^everforest$', 'everforest' },
    { '^kanagawa', 'kanagawa.nvim' },
    { '^catppuccin', 'catppuccin' },
    { '^eink$', 'eink.nvim' },
}

vim.api.nvim_create_autocmd('ColorSchemePre', {
    group = my_augroup,
    desc = 'Load colorscheme plugin before applying it',
    callback = function(ev)
        for _, item in ipairs(colorscheme_patterns) do
            if ev.match:find(item[1]) then
                pack.load(item[2])
                return
            end
        end
    end,
})
