require('nvim-tree').setup({
  view = {
    width = 32,
  },
  git = {
    enable = true,
  },
})

vim.keymap.set('n', '<leader>e', '<cmd>NvimTreeToggle<cr>', { desc = 'Toggle file tree' })
