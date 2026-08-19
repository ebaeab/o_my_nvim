local plugin_path = vim.fn.stdpath('data') .. '\\site\\pack\\core\\opt\\nvim-global\\lua\\nvim-global\\init.lua'

local function patch()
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
