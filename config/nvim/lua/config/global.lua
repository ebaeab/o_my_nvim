require('nvim-global').setup()

local M = {}

M.smart_definition = function()
  local found = false
  if vim.lsp.get_clients({ bufnr = 0 })[1] then
    local ok, res = pcall(vim.lsp.buf_request_sync, 0, 'textDocument/definition', function(client)
      return vim.lsp.util.make_position_params(0, client.offset_encoding)
    end, 2000)
    if ok and res then
      for _, v in pairs(res) do
        if v.result and not vim.tbl_isempty(v.result) then
          found = true
        end
      end
    end
  end
  if found then
    vim.lsp.buf.definition()
  else
    vim.cmd('GlobalFindCursorWordDefinitionAllProject')
  end
end

M.smart_references = function()
  local found = false
  if vim.lsp.get_clients({ bufnr = 0 })[1] then
    local ok, res = pcall(vim.lsp.buf_request_sync, 0, 'textDocument/references', function(client)
      local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
      params.context = { includeDeclaration = false }
      return params
    end, 2000)
    if ok and res then
      for _, v in pairs(res) do
        if v.result and not vim.tbl_isempty(v.result) then
          found = true
        end
      end
    end
  end
  if found then
    vim.lsp.buf.references()
  else
    vim.cmd('GlobalFindCursorWordReferenceAllProject')
  end
end

vim.keymap.set('n', '<leader>ld', M.smart_definition, { desc = 'LSP definitions (gtags fallback)' })
vim.keymap.set('n', '<leader>lr', M.smart_references, { desc = 'LSP references (gtags fallback)' })
vim.keymap.set('n', '<leader>gs', '<cmd>Global current_project_definitions_smart<CR>', { desc = 'gtags: fuzzy search symbols' })

vim.keymap.set('n', '<C-leftmouse>', M.smart_definition, { desc = 'Definition (LSP -> gtags)' })
vim.keymap.set('n', '<M-leftmouse>', M.smart_references, { desc = 'References (LSP -> gtags)' })

vim.keymap.set('n', '<X1Mouse>', '<C-o>', { desc = 'Jump back (jump list)' })
vim.keymap.set('n', '<X2Mouse>', '<C-i>', { desc = 'Jump forward (jump list)' })

return M
