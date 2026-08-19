local sep = package.config:sub(1, 1) == '\\' and '\\' or '/'
local is_win = sep == '\\'

local plugin_path = vim.fn.stdpath('data')
  .. sep .. 'site' .. sep .. 'pack' .. sep .. 'core' .. sep .. 'opt'
  .. sep .. 'nvim-global' .. sep .. 'lua' .. sep .. 'nvim-global' .. sep .. 'init.lua'

local function patch()
  if not is_win then
    return
  end

  if vim.fn.filereadable(plugin_path) == 0 then
    return
  end

  local lines = vim.fn.readfile(plugin_path)
  local patched = false
  for i, line in ipairs(lines) do
    if line:find('2>/dev/null', 1, true) then
      lines[i] = line:gsub('2>/dev/null', '2>NUL', 1)
      patched = true
    end
  end

  if patched then
    vim.fn.writefile(lines, plugin_path)
  end
end

patch()
