local pack = require 'pack'

require 'plugins.utils'
require 'plugins.colorscheme'
require 'plugins.cli_tools'
require 'plugins.completion'
require 'plugins.dap'
require 'plugins.fuzzy_finder'
require 'plugins.langs'
require 'plugins.lsp'
require 'plugins.org'
require 'plugins.snacks'
require 'plugins.text_edit'
require 'plugins.treesitter'
require 'plugins.ui'

pack.flush()
