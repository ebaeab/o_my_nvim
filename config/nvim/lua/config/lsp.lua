vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    local opts = { buffer = ev.buf }
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
    vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
    vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, opts)
    vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)
    vim.keymap.set('n', '<leader>rn', vim.lsp.buf.rename, opts)
    vim.keymap.set('n', '<leader>ca', vim.lsp.buf.code_action, opts)
    vim.keymap.set('n', '[d', vim.diagnostic.goto_prev, opts)
    vim.keymap.set('n', ']d', vim.diagnostic.goto_next, opts)
    vim.keymap.set('n', '<leader>dl', vim.diagnostic.open_float, opts)
  end,
})

-- clangd 无 compile_commands.json 时只以 fallback 模式运行，无法解析项目头文件
-- （表现为"不启动/不能跳转"）。根因：clangd 只从源文件所在目录向上查找编译
-- 数据库，若它位于 build/ 等子目录则永远找不到——这是用户手动建 .clangd
-- （CompilationDatabase: ...）的原因。这里自动探测 build 子目录并注入
-- compilationDatabasePath，无需手动 .clangd。
-- fallbackFlags 仅在没有编译数据库时兜底（如单文件测试），有数据库时被忽略。

vim.lsp.config('clangd', {
  -- 扩大项目根标记：含 CMake/Makefile 的项目即使无 .git 也能定位根目录
  root_markers = {
    { '.clangd', '.clang-tidy', '.clang-format' },
    { 'compile_commands.json', 'compile_flags.txt' },
    { 'CMakeLists.txt', 'Makefile', 'meson.build' },
    { '.git' },
  },
  before_init = function(_, config)
    local root = config.root_dir or vim.fn.getcwd()
    local cdb = vim.fn.glob(root .. '/compile_commands.json', false, true)
    if #cdb == 0 then
      cdb = vim.fn.glob(root .. '/{build,cmake-build-*,bin,out}/compile_commands.json', true, true)
    end
    if #cdb > 0 then
      config.init_options = config.init_options or {}
      config.init_options.compilationDatabasePath = vim.fn.fnamemodify(cdb[1], ':h')
    end
  end,
  init_options = {
    fallbackFlags = {
      '-std=c17',
    },
  },
})

vim.lsp.enable('clangd')
vim.lsp.enable('pyright')
