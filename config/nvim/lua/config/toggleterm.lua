require('toggleterm').setup({
  direction = 'horizontal',
  size = 15,
  start_in_insert = true,
  close_on_exit = true,
  persist_size = true,
  persist_mode = true,
  float_opts = { border = 'curved' },
})

vim.keymap.set({ 'n', 't' }, '<C-\\>', '<cmd>ToggleTerm<CR>', { desc = 'Toggle terminal' })
vim.keymap.set('n', '<leader>tf', '<cmd>ToggleTerm direction=float<CR>', { desc = 'Terminal: float' })
vim.keymap.set('n', '<leader>th', '<cmd>ToggleTerm direction=horizontal<CR>', { desc = 'Terminal: horizontal' })
vim.keymap.set('n', '<leader>tv', '<cmd>ToggleTerm direction=vertical<CR>', { desc = 'Terminal: vertical' })