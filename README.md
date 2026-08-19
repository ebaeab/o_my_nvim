# Offline Pack - 离线开发工具包

本项目是一个便携式离线开发工具包，集成了多个常用的开发工具和编辑器，方便在没有网络环境下进行软件开发工作。支持 Linux 与 Windows。

## 包含组件

- **GNU Global**：源代码标签系统，支持多种编程语言的符号索引和代码导航。
- **Neovim**：现代化的 Vim 编辑器重构版本，集成 LSP、补全、文件树等插件。
- **Neovide**：Neovim 图形界面客户端。

## 目录结构

```
offline-pack/
├── apps/
│   ├── global/          # GNU Global 工具集
│   ├── neovide/         # Neovim 图形界面
│   └── neovim/          # Neovim 核心编辑器
├── config/nvim/         # Neovim 配置（init.lua + 各模块）
├── data/nvim-data/      # 离线数据：插件、treesitter 查询/queries 与 revision、mason 注册表
├── data/parsers/        # treesitter 解析器（按平台分包：linux/、windows/，各 18 个）
├── tools/
│   ├── fetch-linux.sh   # 拉取/编译 Linux 二进制（nvim/neovide/global）
│   └── fetch-plugins.sh # 按 nvim-pack-lock.json 下载全部插件
├── deploy.sh            # Linux 一键部署
├── deploy.ps1           # Windows 一键部署
└── neovide-config.toml  # Neovide 配置（字体等）
```

## 主要特性

- **完全离线可用**：插件、解析器、依赖均已打包进仓库，部署无需网络
- **便携式设计**：可直接复制到 USB 设备或不同电脑上使用
- **集成开发环境**：编辑器、补全、LSP、标签系统等常用工具开箱即用
- **跨平台支持**：Linux（deploy.sh）与 Windows（deploy.ps1）

## 快速开始（Linux）

在联网环境下执行一次 `fetch` 脚本，之后可完全离线使用：

```bash
# 1. 拉取/编译 Linux 二进制（nvim、neovide、GNU global）
#    已安装的组件会自动跳过
./tools/fetch-linux.sh

# 2. 按 nvim-pack-lock.json 下载全部插件（已下载的跳过）
./tools/fetch-plugins.sh

# 3. 部署到本机（~/.config、~/.local/share、~/.local/bin）
./deploy.sh
```

部署完成后开启新终端：

```bash
nvim        # 或 neovide 启动图形界面
```

> 提示：如果系统已安装 nvim，`fetch-linux.sh` 与 `deploy.sh` 会跳过 nvim 的下载/部署，直接使用系统版本。

## 离线部署

将整个仓库复制到无网络的机器，然后只需执行 `./deploy.sh`（Linux）或 `deploy.ps1`（Windows）即可。所有插件与 treesitter 解析器均已包含在 `data/` 中。

> treesitter 解析器为平台相关二进制（Linux 为 ELF `.so`，Windows 为 PE32+ DLL），
> 存放在 `data/parsers/{linux,windows}/`。部署脚本会根据所在平台自动拷贝
> 对应的 18 个解析器到 `site/parser/`，无需额外配置。

## GNU Global（gtags）代码索引

gtags 是"无需编译"的纯文本全项目索引：在项目根目录生成
`GTAGS / GRTAGS / GPATH` 三个数据库文件，未打开的文件也能搜定义和引用。
用于 LSP 无法覆盖的场景（无 compile_commands.json、跨目录、C 语言项目等）。

### 1. 生成/刷新索引

在项目根目录启动 nvim/neovide 后执行：

```
:GlobalUpdateTags
```

- 无 `GTAGS` 时全量生成；已有则增量更新。
- 修改代码后务必再跑一次 `:GlobalUpdateTags`，否则结果是旧的。

也可在命令行直接生成：

```bash
cd <项目根目录>
gtags          # 首次生成
global -u      # 增量更新
```

> Linux 下 `gtags/global` 已由 `tools/fetch-linux.sh` 编译到 `~/.local/bin/`。

### 2. 命令行验证

```bash
global -d -x <符号>   # 查定义
global -r -x <符号>   # 查引用
```

### 3. 管理多个项目

```vim
:GlobalAddProject <路径>   " 添加其他项目（自动生成 GTAGS，或复用已有的）
:GlobalRemoveProject <n>   " 按编号移除其他项目
:GlobalShowProjects        " 查看当前/其他项目
:GlobalAddKernelHeaders    " 添加内核头文件目录（Linux）
:GlobalAddLibcHeader       " 添加 libc 头文件目录
:Global                    " 打开命令菜单（选择任意查找动作）
```

## 代码跳转快捷键

在 nvim / neovide 中，光标停到符号上即可跳转：

| 键位 | 功能 |
|---|---|
| `<space>ld` | 智能跳转定义：优先 LSP，无结果自动 fallback 到 gtags 全项目 |
| `<space>lr` | 智能跳转引用：优先 LSP，无结果自动 fallback 到 gtags 全项目 |
| `<space>gs` | gtags 全项目符号模糊搜索（Telescope，可输入子串如 `NFC_`、`Init`） |
| `gd` / `gD` / `gi` / `gr` | LSP 定义 / 声明 / 实现 / 引用 |
| `<C-leftmouse>` | 鼠标 Ctrl+点击：定义跳转（LSP → gtags） |
| `<M-leftmouse>` | 鼠标 Alt+点击：引用跳转 |
| 鼠标侧键 后退 / 前进 | 跳转历史后退（`<C-o>`）/ 前进（`<C-i>`） |

> 智能跳转逻辑：先问 LSP（有 compile db 时最准），2 秒无结果则自动
> 调用 gtags 完成跨文件搜索，保证"总有结果"。

## 使用说明

具体使用方法请参考各组件的官方文档：
- [GNU Global 文档](https://www.gnu.org/software/global/)
- [Neovim 文档](https://neovim.io/doc/)
- [Neovide 文档](https://github.com/neovide/neovide)

## 许可证

本项目包含多个组件，各组件采用不同的开源许可证。具体许可证信息请参阅 LICENSE 文件及各组件的 LICENSE 文件。