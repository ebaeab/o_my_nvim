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
├── data/nvim-data/      # 离线数据：插件、treesitter 解析器、mason 注册表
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

将整个仓库复制到无网络的机器，然后只需执行 `./deploy.sh`（Linux）或 `deploy.ps1`（Windows）即可。所有插件、treesitter 解析器均已包含在 `data/nvim-data/` 中。

## 使用说明

具体使用方法请参考各组件的官方文档：
- [GNU Global 文档](https://www.gnu.org/software/global/)
- [Neovim 文档](https://neovim.io/doc/)
- [Neovide 文档](https://github.com/neovide/neovide)

## 许可证

本项目包含多个组件，各组件采用不同的开源许可证。具体许可证信息请参阅 LICENSE 文件及各组件的 LICENSE 文件。