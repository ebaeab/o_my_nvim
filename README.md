

# Offline Pack - 离线开发工具包

本项目是一个便携式离线开发工具包，集成了多个常用的开发工具和编辑器，方便在没有网络环境下进行软件开发工作。

## 包含组件

### GNU Global
GNU Global 是一个源代码标签系统，支持多种编程语言的符号索引和代码导航功能。

### Neovim
Neovim 是一个现代化的 Vim 编辑器重构版本，提供了丰富的功能和良好的扩展性。

### Neovide
Neovide 是一个基于 Neovim 的图形界面编辑器，提供了更现代化的用户体验。

## 目录结构

```
offline-pack/
├── apps/
│   ├── global/          # GNU Global 工具集
│   │   ├── bin/         # 可执行文件和动态链接库
│   │   └── lib/         # 库文件和配置
│   ├── neovide/         # Neovim 图形界面
│   └── neovim/          # Neovim 核心编辑器
│       ├── bin/         # 可执行文件和依赖库
│       └── share/       # 运行时文件、插件、文档等
└── LICENSE              # 许可证文件
```

## 主要特性

- **完全离线可用**：所有依赖项都已打包，无需网络连接
- **便携式设计**：可直接复制到 USB 设备或不同电脑上使用
- **集成开发环境**：包含编辑器、标签系统等常用开发工具
- **跨平台支持**：提供 Windows 可执行文件

## 使用说明

具体使用方法请参考各组件的官方文档：
- [GNU Global 文档](https://www.gnu.org/software/global/)
- [Neovim 文档](https://neovim.io/doc/)
- [Neovide 文档](https://github.com/neovide/neovide)

## 许可证

本项目包含多个组件，各组件采用不同的开源许可证。具体许可证信息请参阅 LICENSE 文件及各组件的 LICENSE 文件。