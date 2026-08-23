# Offline Pack - 离线开发工具包

便携式离线开发工具包：集成 Neovim + Neovide + GNU Global 及全部插件/LSP/treesitter 解析器，
部署到无网络机器后即可获得开箱即用的编辑环境。支持 Linux 与 Windows。

## 目录结构

```
portable-nvim-kit/
├── apps/                      # 各平台程序本体
│   ├── linux/                 #   Linux 二进制（x86_64 + arm64 双架构）—— 已入库，更新时重跑 fetch-linux.sh
│   ├── nvim/                  #   Neovim (Windows) —— 已入库
│   ├── neovide/               #   Neovide 图形界面 (Windows exe) —— 已入库
│   └── global/                #   GNU Global (Windows) —— 已入库
├── config/
│   └── nvim/                  # Neovim 配置
│       ├── init.lua           #   入口：按顺序加载以下模块
│       └── lua/config/
│           ├── options.lua        # 基础选项
│           ├── plugins.lua        # 插件清单（vim.pack.add）
│           ├── colorscheme.lua    # tokyonight 配色
│           ├── treesitter.lua     # 语法高亮（解析器由离线包预装）
│           ├── lualine.lua        # 状态栏
│           ├── nvimtree.lua       # 文件树
│           ├── telescope.lua      # 模糊查找
│           ├── snacks.lua         # 启动页 dashboard
│           ├── toggleterm.lua     # 内置终端
│           ├── blink.lua          # 补全引擎
│           ├── mason.lua          # LSP 包管理器（离线只读 registry）
│           ├── lsp.lua            # LSP 启用与按键（clangd / pyright）
│           ├── global.lua         # GNU Global 集成（智能跳转：LSP→gtags 兜底）
│           └── patch_global.lua   # 全局补丁
├── data/
│   ├── nvim-data/             # 部署时拷贝为 ~/.local/share/nvim
│   │   ├── site/pack/core/opt/    # 全部 15 个插件源码（离线）
│   │   ├── site/parser-info/      # 解析器元信息
│   │   ├── mason/bin/             # 预装工具：pyright 包装脚本（clangd 见 data/clangd/）
│   │   ├── mason/packages/pyright/# pyright 完整 npm 包（零外部依赖）
│   │   └── mason/registries/      # Mason registry（供 :Mason 浏览，安装仍需网络）
│   ├── clangd/                # clangd 二进制 + 内置头文件，按平台/架构分包
│   │   ├── linux-x86_64/          #   clangd 22.1.6（ELF x86_64）
│   │   ├── linux-arm64/           #   clangd 19.1.7 + lib/clang/19（ELF aarch64）
│   │   ├── windows/               #   clangd 22.1.6（PE exe）
│   │   └── lib/clang/22/          #   clang 22 内置头文件（x86_64/Windows 共用）
│   ├── fonts/                 # Sarasa Term SC ×10（中文，内置少量 Nerd 符号）+ JetBrainsMono Nerd Font ×4（完整 Nerd 图标，fallback）
│   └── parsers/               # treesitter 解析器二进制，按平台/架构分包
│       ├── linux/                 #   Linux x86_64（ELF .so × 18）
│       ├── linux-arm64/           #   Linux arm64（ELF .so × 18）
│       └── windows/               #   PE DLL（扩展名 .so）× 18
├── tools/
│   ├── fetch-linux.sh         # 【联网】拉取 Linux 版 nvim/neovide/global → apps/linux/
│   ├── fetch-clangd.sh        # 【联网】按平台下载 clangd → data/clangd/
│   ├── fetch-fonts.sh         # 【联网】下载 Sarasa Term SC + JetBrainsMono Nerd Font → data/fonts/
│   ├── fetch-plugins.sh       # 【联网】按 nvim-pack-lock.json 下载插件 → data/nvim-data/
│   └── fetch-parsers.sh       # 【联网】编译 treesitter 解析器（linux / linux-arm64，交叉编译）
├── deploy.sh                  # 【离线】Linux 一键部署
├── deploy.ps1                 # 【离线】Windows 一键部署（PowerShell）
├── deploy.cmd                 # 【离线】Windows 双击入口（内部调用 deploy.ps1）
├── config/fontconfig/         # 终端图标 fallback 规则模板（Nerd Font，见 docs/）
├── docs/                      # 排障与使用指南
└── neovide-config.toml        # Neovide 配置（字体等）
```

## 系统依赖

| 环境 | 依赖 |
|------|------|
| 打包机（联网，Linux） | bash、curl、tar、python3、7z（p7zip，fetch-fonts 用） |
| Linux 目标机 | bash（无其他硬性依赖） |
| Windows 目标机 | PowerShell 5.1+（Win10 自带）；双击部署需 cmd |
| Python 语言服务 | **目标机预装 Node.js ≥ 14**（pyright 依赖） |
| C/C++ 语言服务 | 无额外依赖（clangd 已打包） |

## 部署方法与脚本顺序

### 场景一：制作离线包（联网机器，一次性）

```
步骤①（仅 Linux 需要）：./tools/fetch-linux.sh
步骤②（clangd 变更时）：./tools/fetch-clangd.sh
步骤③（字体变更时）：  ./tools/fetch-fonts.sh
步骤④（插件变更时）：  ./tools/fetch-plugins.sh
```

> 所有 fetch 脚本均可重复执行：每个步骤成功后，产物已存在则下次自动跳过
> （按产物检测，如 `apps/linux/nvim/bin/nvim`、各插件 `lua/` 目录、解析器
> rev 戳记）；`-f` 参数强制全部重新执行。仅更新 `parser-info/*.revision`
> 钉住的版本时，重跑 `fetch-parsers.sh` 只会重建受影响的解析器。

| 平台 | 顺序 | 说明 |
|------|------|------|
| Linux x86_64 | `fetch-plugins.sh`（默认） | nvim/neovide/global 二进制已入库（`apps/linux/x86_64/`），开箱即用；仅更新版本时跑 `fetch-linux.sh` |
| Linux arm64 | `fetch-plugins.sh`（默认） | nvim/global（含 gtags-cscope）arm64 构建已入库（`apps/linux/arm64/`），开箱即用；neovide 无官方 arm64 产物，deploy 时会跳过并提示改用终端版 nvim |
| Windows | 无需 fetch | 所有 Windows 二进制已直接入库 |

> arm64 版 GNU global 需要交叉编译（`sudo apt install gcc-aarch64-linux-gnu`），且交叉
> sysroot 需备有 arm64 的 ncurses 开发库——缺库时 `fetch-linux.sh` 会自动降级为不带
> gtags-cscope 的构建并给出提示（可手动从 ports.ubuntu.com 下载
> `libncurses-dev`/`libncurses6`/`libtinfo6` 的 `_arm64.deb` 解包进 sysroot 获得完整支持）。

clangd 已入库（`data/clangd/`），一般无需重跑 `fetch-clangd.sh`；仅在需要更新版本或首次构建时执行。

解析器（按需，联网机上执行一次）：

```bash
./tools/fetch-parsers.sh linux          # x86_64 原生编译
./tools/fetch-parsers.sh linux-arm64 aarch64-linux-gnu-gcc   # 交叉编译 arm64
```

> 交叉编译需先安装 `sudo apt install gcc-aarch64-linux-gnu`。

### 场景二：目标机部署（离线）

把整个仓库拷贝到目标机（U盘/内网均可），然后：

| 平台 | 执行 | 效果 |
|------|------|------|
| Linux | `./deploy.sh` | nvim 完整安装树→`~/.local/nvim`（symlink 到 `~/.local/bin/nvim`），neovide/global→`~/.local/bin`，配置→`~/.config/nvim`，数据→`~/.local/share/nvim`，字体→`~/.local/share/fonts`，Linux 解析器→`site/parser/`，并剥离 treesitter 联网下载块 |
| Windows | 双击 `deploy.cmd`（或右键 deploy.ps1 用 PowerShell 运行） | 同上对应 Windows 路径，自动拷贝 Windows 解析器 |

部署完成后**开启新终端**运行 `nvim` 或 `neovide`。

> 说明：
> - 若系统已有 nvim，deploy 会跳过编辑器本体，仅部署配置与数据。
> - Linux 程序本体按目标机架构自动选择 `apps/linux/{x86_64,arm64}/`（由 `uname -m` 判断，可用环境变量 `LINUX_ARCH` 覆盖）；arm64 无官方 neovide，deploy 会跳过并提示。
> - treesitter 解析器是平台相关二进制，脚本按所在平台/架构自动选择 `data/parsers/{linux,linux-arm64,windows}/`（x86_64 与 arm64 自动区分）。
> - `mason/bin` 会被 mason 自动前置到 PATH，clangd/pyright 无需任何手工配置。

## 支持的语言

| 能力 | 语言 |
|------|------|
| LSP（补全/诊断/跳转/重命名） | C / C++ / Objective-C（clangd：x86_64/Windows 22.1.6，arm64 19.1.7）、Python（pyright 1.1.413） |
| treesitter 高亮/缩进（18 种） | bash、c、cpp、css、go、html、javascript、json、lua、markdown、markdown_inline、python、query、rust、typescript、vim、vimdoc、yaml |
| gtags 符号索引（LSP 缺席时的兜底） | 以 C/C++ 为主（GNU Global 原生支持范围） |

## 快捷键

Leader 键为 `<space>`。

### 智能跳转（LSP 优先 → gtags 兜底）

| 键位 | 功能 |
|---|---|
| `<space>ld` | 跳转定义（LSP 无结果自动转 gtags 全项目搜索） |
| `<space>lr` | 查看引用（同上策略） |
| `<space>gs` | gtags 全项目符号模糊搜索（Telescope） |
| `<C-左键>` | 定义跳转（LSP → gtags） |
| `<M-左键>` | 引用跳转 |
| 鼠标侧键 后退/前进 | 跳转历史 `<C-o>` / `<C-i>` |

### LSP（接入语言服务器后生效，C 与 Python 通用）

| 键位 | 功能 |
|---|---|
| `gd` / `gD` / `gi` | 定义 / 声明 / 实现 |
| `gr` | 引用列表（纯 LSP，无兜底） |
| `K` | 悬浮文档 |
| `<leader>rn` | 重命名 |
| `<leader>ca` | 代码操作 |
| `<leader>li` / `<leader>lt` | 实现 / 类型定义（Telescope） |
| `<leader>ls` / `<leader>lw` | 文档符号 / 工作区符号（Telescope） |
| `[d` / `]d` | 上一个 / 下一个诊断 |
| `<leader>dl` | 诊断详情浮窗 |

### 文件与搜索

| 键位 | 功能 |
|---|---|
| `<leader>e` | 文件树开关（NvimTree） |
| `<leader>ff` | 按名字找文件 |
| `<leader>fg` | 全项目内容搜索（live grep） |
| `<leader>fb` / `<leader>fr` | 缓冲区 / 最近文件 |
| `<leader>fh` | 帮助标签 |

### 内置终端（toggleterm）

| 键位 | 功能 |
|---|---|
| `<C-\>` | 切换终端（普通/插入模式均可） |
| `<leader>tf` / `<leader>th` / `<leader>tv` | 浮动 / 水平 / 垂直终端 |

### 启动页（snacks dashboard）

`f` 打开文件 · `e` 打开目录 · `n` 新建文件 · `d` 新建目录 · `r` 最近文件 · `q` 退出

## gtags 索引维护

在项目根目录的 nvim 会话中执行 `:GlobalUpdateTags` 生成/增量更新索引；
修改代码后记得重跑，否则结果是旧的。多项目管理：

```vim
:GlobalAddProject <路径>    " 登记其他项目
:GlobalShowProjects         " 查看
:Global                     " 打开命令菜单
```

命令行验证：`global -d -x <符号>`（定义）、`global -r -x <符号>`（引用）。

## 已知限制

- Mason 面板可浏览 registry，但在线安装新包需要网络；clangd/pyright 已预装不受影响。
- 新增插件需在联网机上重跑 `tools/fetch-plugins.sh` 并提交 `nvim-pack-lock.json`。
- 打包插件已删除各自自带的 `tests/` 目录（测试代码与夹具，运行时不会加载，节省约 21M）；插件版本更新（lockfile rev 变更）重跑 `fetch-plugins.sh` 会带回完整源码包，可再次删除。
- Windows 的 treesitter 解析器扩展名为 `.so` 但实为 PE DLL，Neovim 加载时不区分扩展名，属正常现象。
- Linux arm64 的 clangd 为 19.1.7：clangd 独立仓库无 arm64 产物，LLVM 20+ 官方也只剩 ~1.7GB 全量包，故 arm64 采用 LLVM 19.1.7 的轻量 aarch64 发布（`tools/fetch-clangd.sh` 可复现）。

## 使用说明

各组件官方文档：
- [Neovim](https://neovim.io/doc/) · [Neovide](https://github.com/neovide/neovide) · [GNU Global](https://www.gnu.org/software/global/) · [clangd](https://clangd.llvm.org/) · [pyright](https://github.com/microsoft/pyright)

## 许可证

本项目包含多个组件，各组件采用不同的开源许可证。具体许可证信息请参阅 LICENSE 文件及各组件的 LICENSE 文件。
