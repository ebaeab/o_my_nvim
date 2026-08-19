vim.env.CC = 'gcc'

require('nvim-treesitter').setup()

local parsers = {
  'lua', 'vim', 'vimdoc', 'query',
  'markdown', 'markdown_inline',
  'bash', 'c', 'cpp', 'go', 'rust',
  'python', 'javascript', 'typescript',
  'json', 'yaml', 'html', 'css',
}
require('nvim-treesitter').install(parsers):wait(300000)

vim.api.nvim_create_autocmd('FileType', {
  callback = function()
    pcall(vim.treesitter.start)
  end,
})
