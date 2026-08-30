# Neovim 从零配置指南（Windows + scoop + Neovide + gtags）

> 本文档完整记录了一套可复现的 Neovim 配置流程：从安装到最终可用的
> "Neovide + gtags 全项目索引 + LSP 智能跳转" 开发环境。
> 全部内容基于 Windows + scoop 环境实测。

---

## 目录

1. [前置环境准备](#1-前置环境准备)
2. [安装 Neovim](#2-安装-neovim)
3. [创建配置目录与 init.lua](#3-创建配置目录与-initlua)
4. [插件声明（vim.pack 原生安装）](#4-插件声明vimpack-原生安装)
5. [编写各模块配置](#5-编写各模块配置)
6. [安装 GNU global（gtags）](#6-安装-gnu-globalgtags)
7. [安装并启动 Neovide](#7-安装并启动-neovide)
8. [日常使用流程](#8-日常使用流程)
9. [完整键位表](#9-完整键位表)
10. [常见问题排查](#10-常见问题排查)

---

## 1. 前置环境准备

### 1.1 安装 scoop

PowerShell 中执行：

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
irm get.scoop.sh | iex
```

安装必要 bucket：

```powershell
scoop bucket add extras
scoop bucket add main
```

### 1.2 安装基础工具

```powershell
scoop install git        # git（vim.pack 拉取插件依赖它）
scoop install curl       # 备用下载工具
```

### 1.3 安装 gcc（treesitter 编译解析器需要）

Windows 下 nvim 默认找 MSVC `cl.exe`，编译 treesitter 解析器会失败。
安装 MSYS2 的 gcc 并让 nvim 使用它：

```powershell
scoop install msys2
```

> 注意：配置里 treesitter 模块通过 `vim.env.CC = 'gcc'` 强制使用 gcc（见 5.3 节）。
> 若 gcc 不在 PATH，需手动把 MSYS2 的 bin 加入环境变量 PATH，
> 例如：`C:\Users\<用户名>\scoop\apps\msys2\current\mingw64\bin`

---

## 2. 安装 Neovim

```powershell
scoop install neovim
nvim --version   # 验证，>= 0.12 即可
```

> 本文基于 NVIM v0.12.4 实测。0.11 以上已支持鼠标侧键 X1/X2（PR #32144），
> 但在终端里受终端/ConPTY 限制（见第 7 节），建议用 Neovide 获得侧键支持。

---

## 3. 创建配置目录与 init.lua

Windows 下 nvim 配置目录为：

```
%LOCALAPPDATA%\nvim\     （即 C:\Users\<用户名>\AppData\Local\nvim）
```

创建结构：

```
nvim/
├── init.lua                 # 入口
└── lua/
    └── config/
        ├── options.lua      # 基础选项
        ├── plugins.lua      # 插件声明（vim.pack.add）
        ├── colorscheme.lua  # 主题
        ├── treesitter.lua   # 语法高亮
        ├── lualine.lua      # 状态栏
        ├── nvimtree.lua     # 文件树
        ├── telescope.lua    # 模糊搜索
        ├── snacks.lua       # 启动页 dashboard
        ├── toggleterm.lua   # 内置终端
        ├── mason.lua        # LSP 服务器管理
        ├── lsp.lua          # LSP 配置（clangd / pyright）
        ├── blink.lua        # 补全
        ├── patch_global.lua # gtags 插件 Windows 补丁
        └── global.lua       # gtags 集成 + 智能跳转
```

### 3.1 init.lua

```lua
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

require('config.options')
require('config.plugins')
require('config.colorscheme')
require('config.treesitter')
require('config.lualine')
require('config.nvimtree')
require('config.telescope')
require('config.snacks')
require('config.toggleterm')
require('config.mason')
require('config.lsp')
require('config.blink')
require('config.patch_global')
require('config.global')
```

> `patch_global` 必须在 `global` 之前加载（它先修好插件源码再 require 插件）。

---

## 4. 插件声明（vim.pack 原生安装）

Nvim 0.12 提供内置 `vim.pack.add()`，无需任何插件管理器。

### 4.1 `lua/config/plugins.lua`

```lua
vim.pack.add({
  'https://github.com/folke/tokyonight.nvim',

  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },

  'https://github.com/nvim-lualine/lualine.nvim',

  'https://github.com/nvim-tree/nvim-tree.lua',
  'https://github.com/nvim-tree/nvim-web-devicons',

  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/nvim-telescope/telescope.nvim',

  'https://github.com/folke/snacks.nvim',

  'https://github.com/akinsho/toggleterm.nvim',

  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/mason-org/mason-lspconfig.nvim',

  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range('1.0') },
  'https://github.com/rafamadriz/friendly-snippets',

  'https://github.com/rargo/nvim-global',
})
```

### 4.2 首次安装插件

```powershell
nvim --headless "+lua require('config.plugins')" "+qa"
```

> 插件装到 `nvim-data/site/pack/core/opt/`（即
> `C:\Users\<用户名>\AppData\Local\nvim-data\site\pack\core\opt\`）。
> 版本锁记录在 `nvim-data/nvim-pack-lock.json`。

> 网络提示：github 不稳定时安装会失败，**重试几次**即可（实测第三次成功）。
> 若一直失败，见 [7.2 节](#72-gh-手动下载替代方案) 用 `gh` 手动拉取。

---

## 5. 编写各模块配置

### 5.1 `lua/config/options.lua`

```lua
local opt = vim.opt

opt.number = true
opt.relativenumber = true
opt.signcolumn = 'yes'

opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.smartindent = true
opt.wrap = false

opt.ignorecase = true
opt.smartcase = true

opt.termguicolors = true

opt.undofile = true
opt.swapfile = false
opt.backup = false

opt.splitright = true
opt.splitbelow = true

opt.clipboard = 'unnamedplus'

opt.mouse = 'a'
```

### 5.2 `lua/config/colorscheme.lua`

```lua
require('tokyonight').setup({
  style = 'night',
  transparent = false,
})

vim.cmd.colorscheme('tokyonight')
```

### 5.3 `lua/config/treesitter.lua`

```lua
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
```

> 关键：`vim.env.CC = 'gcc'` —— 编译解析器必须用 gcc，否则 Windows 默认找
> MSVC `cl.exe` 直接失败。首次启动会下载并编译解析器，最多等 300 秒。

### 5.4 `lua/config/lualine.lua`

```lua
require('lualine').setup({
  options = {
    theme = 'tokyonight',
    component_separators = { left = '', right = '' },
    section_separators = { left = '', right = '' },
  },
})
```

### 5.5 `lua/config/nvimtree.lua`

```lua
require('nvim-tree').setup({
  view = {
    width = 32,
  },
  git = {
    enable = true,
  },
})

vim.keymap.set('n', '<leader>e', '<cmd>NvimTreeToggle<cr>', { desc = 'Toggle file tree' })
```

### 5.6 `lua/config/telescope.lua`

```lua
local telescope = require('telescope')
telescope.setup({})

local builtin = require('telescope.builtin')
vim.keymap.set('n', '<leader>ff', builtin.find_files, { desc = 'Find files' })
vim.keymap.set('n', '<leader>fg', builtin.live_grep, { desc = 'Live grep' })
vim.keymap.set('n', '<leader>fb', builtin.buffers, { desc = 'Buffers' })
vim.keymap.set('n', '<leader>fh', builtin.help_tags, { desc = 'Help tags' })
vim.keymap.set('n', '<leader>fr', builtin.oldfiles, { desc = 'Recent files' })

vim.keymap.set('n', '<leader>li', builtin.lsp_implementations, { desc = 'LSP implementations' })
vim.keymap.set('n', '<leader>lt', builtin.lsp_type_definitions, { desc = 'LSP type definitions' })
vim.keymap.set('n', '<leader>ls', builtin.lsp_document_symbols, { desc = 'LSP document symbols' })
vim.keymap.set('n', '<leader>lw', builtin.lsp_workspace_symbols, { desc = 'LSP workspace symbols' })
```

### 5.7 `lua/config/snacks.lua`（启动页）

```lua
require('snacks').setup({
  dashboard = {
    preset = {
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
```

> `create_file` / `create_dir` 为文件内定义的本地函数，完整内容见源码。
> 启动 nvim 不带参数即显示 dashboard。

### 5.8 `lua/config/toggleterm.lua`（内置终端）

```lua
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
```

### 5.9 `lua/config/mason.lua`

```lua
require('mason').setup()

require('mason-lspconfig').setup({
  ensure_installed = {},
  automatic_enable = true,
})
```

> LSP 服务器用 Mason 图形界面安装：`:Mason`，搜索安装（如 clangd）。
> 本文项目用 clangd（scoop 装 llvm 自带，也可 Mason 装）、pyright（需 Node.js ≥ 14）。
> 离线包用户无需此步：clangd 与 pyright 已预装在 `mason/bin`，开箱即用。

### 5.10 `lua/config/lsp.lua`

```lua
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

vim.lsp.enable('clangd')
vim.lsp.enable('pyright')
```

> `pyright` 为 Python 提供补全/诊断/跳转，依赖系统 Node.js（≥ 14）。

### 5.11 `lua/config/blink.lua`

```lua
require('blink.cmp').setup({
  keymap = { preset = 'default' },
  appearance = {
    nerd_font_variant = 'mono',
  },
  completion = {
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 200,
    },
    ghost_text = { enabled = true },
    accept = {
      auto_brackets = { enabled = true },
    },
  },
  sources = {
    default = { 'lsp', 'path', 'snippets', 'buffer' },
  },
  fuzzy = { implementation = 'prefer_rust' },
})
```

### 5.12 `lua/config/patch_global.lua`（Windows 关键补丁）

**背景**：`nvim-global` 插件在 `tag_file_exist()` 里硬编码了 Unix 重定向
`2>/dev/null`，Windows 的 cmd.exe 没有 `/dev/null`，命令必然失败返回空 → 插件
误判"没有 GTAGS 库"，所有搜索返回空。这是插件 bug，不是环境问题。

本模块每次启动自动扫描插件源码，把 `2>/dev/null` 替换为 `2>NUL`。
插件更新后重启 nvim 自动重打，一劳永逸。

```lua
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
```

### 5.13 `lua/config/global.lua`（gtags 集成 + 智能跳转）

核心逻辑：`smart_definition` / `smart_references` 先问 LSP，**有结果用 LSP，
没有（如无 compile db）自动 fallback 到 gtags 全项目搜索**。

> 关键点：探测请求必须用函数形式为每个 client 构造含光标位置的 params
> （`make_position_params`），直接传 `{ context = ... }` 之类静态表会因缺少
> `textDocument/position` 被服务器拒绝，导致永远走 gtags 兜底。

```lua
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
```

---

## 6. 安装 GNU global（gtags）

gtags 提供"不编译、纯文本全项目索引"：在项目根目录生成
`GTAGS/GRTAGS/GPATH` 三个数据库文件，未打开的文件也能搜定义和引用。

### 6.1 scoop 安装

```powershell
scoop search global        # 确认 main 桶有 global
scoop install global
global --version           # 验证
```

> 实测安装过一次失败（下载源 502），重试即可。`scoop which global` 可查看路径。

### 6.2 在项目根生成索引

在项目根目录（如 `D:\jhx\esp32-example\hello_world`）启动 nvim/neovide，执行：

```
:GlobalUpdateTags
```

- 无 GTAGS 时：全量生成
- 已有 GTAGS 时：增量更新

> 修改代码后务必再跑一次 `:GlobalUpdateTags`，否则结果可能是旧的。

### 6.3 验证

```powershell
cd <项目根目录>
global -d -x <符号>     # 查定义
global -r -x <符号>     # 查引用
```

示例输出（定义）：

```
NFC_Init   32  components/esp-idf-rc522/user_nfc.c  void NFC_Init(void)
```

---

## 7. 安装并启动 Neovide

### 7.1 scoop 安装

```powershell
scoop install neovide
neovide --version    # 验证，>= 0.16 支持侧键
```

### 7.2 gh 手动下载替代方案

> scoop 直接下载 github release 经常超时/被重置。若失败，用 `gh` 手动下载：

```powershell
mkdir %TEMP%\neovide
cd %TEMP%\neovide
gh release download 0.16.2 -R neovide/neovide --pattern "neovide.exe.zip" --clobber
```

然后解压到 scoop 应用目录：

```powershell
Expand-Archive neovide.exe.zip -DestinationPath "C:\Users\<用户名>\scoop\apps\neovide\current" -Force
scoop shim add neovide "C:\Users\<用户名>\scoop\apps\neovide\current\neovide.exe"
```

### 7.3 配置（可选）

Neovide 在 Windows 读 `%APPDATA%\neovide\config.toml`：

```powershell
New-Item -ItemType Directory -Path "$env:APPDATA\neovide" -Force
```

```toml
# %APPDATA%\neovide\config.toml
[font]
size = 12
```

### 7.4 为什么要用 Neovide（鼠标侧键）

- nvim 的 TUI 从 0.11 起支持侧键 `<X1Mouse>`/`<X2Mouse>`，
  但事件要经「终端 → ConPTY → nvim」转发，**Windows Terminal 对侧键 XButton
  的转发一直有问题**（微软 issue #376 长期未彻底修复），实测 nvim 收不到侧键。
- **Neovide 是 GUI，直接走 nvim API，不经终端，侧键原生可用**。
- Neovide 与 nvim 共享同一份 `init.lua` 配置，键位插件完全一致，
  只是启动命令不同：

```powershell
nvim               # 终端版
neovide            # GUI 版（推荐日常使用）
neovide .          # 打开当前项目目录
```

---

## 8. 日常使用流程

1. 启动：`neovide`（GUI）或 `nvim`（终端）
2. 打开项目：`neovide .` 或用 `<space>e` 文件树、`<space>ff` 找文件
3. 首次进入项目（或改完代码）：`:GlobalUpdateTags` 刷新 gtags 索引
4. 符号跳转：光标停符号上 → `<space>ld`（定义）/ `<space>lr`（引用）
   - 优先 LSP（有 compile db 时最准），没有则自动用 gtags 兜底
5. 鼠标侧键前进/后退：跳转后返回 / 重进
6. 模糊搜符号：`<space>gs` 输入子串（如 `NFC_`、`Init`、`nfcinit`）

---

## 9. 完整键位表

| 键位 | 功能 |
|---|---|
| `<space>ff` | 找文件 |
| `<space>fg` | 全文 grep（正则） |
| `<space>fb` | 已打开缓冲区 |
| `<space>fh` | 帮助文档 |
| `<space>fr` | 最近打开的文件 |
| `<space>e` | 切换文件树 |
| `<space>gs` | gtags 全项目符号模糊搜索 |
| `<space>ld` | 智能定义跳转（LSP → gtags） |
| `<space>lr` | 智能引用跳转（LSP → gtags） |
| `<space>li` / `<space>lt` | LSP 实现 / 类型定义 |
| `<space>ls` / `<space>lw` | LSP 文档内 / 工作区符号 |
| `<space>rn` | 重命名 |
| `<space>ca` | code action |
| `<space>dl` | 诊断浮窗 |
| `[d` / `]d` | 上/下一个诊断 |
| `gd` / `gD` / `gi` / `gr` | LSP 定义/声明/实现/引用 |
| `K` | 悬停文档 |
| `<C-\>` | 切换内置终端（普通/插入模式） |
| `<space>tf` / `<space>th` / `<space>tv` | 浮动 / 水平 / 垂直终端 |
| `<C-leftmouse>` | 定义跳转（VSCode 式 Ctrl+点击） |
| `<M-leftmouse>` | 引用跳转 |
| 鼠标侧键后退（X1） | `<C-o>` 跳转历史后退 |
| 鼠标侧键前进（X2） | `<C-i>` 跳转历史前进 |
| `:GlobalUpdateTags` | 刷新 gtags 索引 |
| `:Mason` | 管理 LSP 服务器 |

---

## 10. 常见问题排查

### Q1：`<space>ld`/`<space>lr` 跳转没反应或结果全空

大概率是 gtags Windows 补丁失效（插件更新覆盖了 patch）。检查：

```powershell
# 确认插件源码已打补丁（应输出 2>NUL 而非 2>/dev/null）
Select-String -Path "$env:LOCALAPPDATA\nvim-data\site\pack\core\opt\nvim-global\lua\nvim-global\init.lua" -Pattern "2>NUL"
```

若无输出，重启 nvim 让 `patch_global.lua` 重新打补丁。

### Q2：结果搜不到刚写的代码

gtags 是静态快照，改完代码先跑 `:GlobalUpdateTags`。

### Q3：treesitter 编译失败 / 解析器装不上

确认 `vim.env.CC = 'gcc'` 存在（5.3 节），且 gcc 在 PATH。
首次安装可能很慢（最多 300 秒），耐心等待。

### Q4：scoop / nvim 下载 github 超时

网络对 github 不稳定，重试几次；或用 `gh` 手动下载（7.2 节）。

### Q5：鼠标侧键在终端里没反应

正常现象——Windows Terminal 不转发侧键。改用 Neovide（第 7 节）。

### Q6：clangd 无法跨文件跳转

无 `compile_commands.json` 时 clangd 只能索引已打开文件。
这是 LSP 的固有限制，此时由 gtags 兜底完成跨文件跳转。

本配置已内置自动探测：clangd 启动前会在项目根、`build/`、`cmake-build-*`、
`bin/`、`out/` 等常见构建目录中查找 `compile_commands.json` 并自动注入
`compilationDatabasePath`——CMake 项目只需开启
`-DCMAKE_EXPORT_COMPILE_COMMANDS=ON` 生成到构建目录即可，**无需**手动创建
`.clangd` 或符号链接。

其它情况如需 LSP 全量索引：在项目根放 `compile_flags.txt`（clangd 原生支持，
比 `.clangd` 更简单），或用 `.clangd` 的 `CompilationDatabase:` 指定。
