# Offline Pack - Offline Development Toolkit

This project is a portable offline development toolkit that integrates multiple common development tools and editors, facilitating software development work in environments without network connectivity.

## Included Components

### GNU Global
GNU Global is a source code tagging system that supports symbol indexing and code navigation features for multiple programming languages.

### Neovim
Neovim is a modern refactoring of the Vim editor, offering rich features and good extensibility.

### Neovide
Neovide is a GUI editor based on Neovim, providing a more modern user experience.

## Directory Structure

```
offline-pack/
├── apps/
│   ├── global/          # GNU Global Toolset
│   │   ├── bin/         # Executables and dynamic link libraries
│   │   └── lib/         # Library files and configurations
│   ├── neovide/         # Neovim GUI
│   └── neovim/          # Neovim Core Editor
│       ├── bin/         # Executables and dependency libraries
│       └── share/       # Runtime files, plugins, documentation, etc.
└── LICENSE              # License file
```

## Key Features

- **Fully Offline Capable**: All dependencies are packaged, requiring no network connection
- **Portable Design**: Can be copied directly to USB devices or used on different computers
- **Integrated Development Environment**: Includes editors, tag systems, and other common development tools
- **Cross-Platform Support**: Provides Windows executables

## Usage Instructions

For specific usage instructions, please refer to the official documentation for each component:
- [GNU Global Documentation](https://www.gnu.org/software/global/)
- [Neovim Documentation](https://neovim.io/doc/)
- [Neovide Documentation](https://github.com/neovide/neovide)

## License

This project includes multiple components, each adopting different open source licenses. Please refer to the LICENSE file and the LICENSE files of each component for specific license information.