local function create_file()
  local name = vim.fn.input({ prompt = 'New file: ', completion = 'file' })
  if name == '' then
    return
  end
  local dir = vim.fn.expand('%:p:h')
  if dir == '' then
    dir = vim.fn.getcwd()
  end
  vim.cmd.edit(vim.fs.joinpath(dir, name))
end

local function create_dir()
  local name = vim.fn.input('New directory: ')
  if name == '' then
    return
  end
  vim.fn.mkdir(vim.fn.expand(name), 'p')
  vim.notify('Created directory: ' .. name, vim.log.levels.INFO)
end

require('snacks').setup({
  dashboard = {
    sections = {
      { section = 'header' },
      { section = 'keys', gap = 1, padding = 1 },
    },
    preset = {
      header = table.concat({
        '███████╗██╗     ███████╗ ██████╗  ██████╗ ',
        '██╔════╝██║     ██╔════╝██╔═══██╗██╔═══██╗',
        '█████╗  ██║     █████╗  ██║   ██║██║   ██║',
        '██╔══╝  ██║     ██╔══╝  ██║   ██║██║   ██║',
        '██║     ███████╗██║     ╚██████╔╝╚██████╔╝',
        '╚═╝     ╚══════╝╚═╝      ╚═════╝  ╚═════╝ ',
      }, '\n'),
      keys = {
        { icon = ' ', key = 'f', desc = 'Open file', action = ':lua require("telescope.builtin").find_files()' },
        { icon = ' ', key = 'e', desc = 'Open directory', action = ':NvimTreeOpen' },
        { icon = ' ', key = 'n', desc = 'New file', action = create_file },
        { icon = ' ', key = 'd', desc = 'New directory', action = create_dir },
        { icon = ' ', key = 'r', desc = 'Recent files', action = ':lua require("telescope.builtin").oldfiles()' },
        { icon = ' ', key = 'q', desc = 'Quit', action = ':qa' },
      },
    },
  },
})
