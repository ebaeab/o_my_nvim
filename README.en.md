# Offline Pack - Offline Development Toolkit

This project is a portable offline development toolkit that integrates multiple common development tools and editors, facilitating software development work in environments without network connectivity. Supports both Linux and Windows.

## Included Components

- **GNU Global**: A source code tagging system supporting symbol indexing and code navigation for multiple languages.
- **Neovim**: A modern refactoring of the Vim editor, bundled with LSP, completion, file-tree and other plugins.
- **Neovide**: A GUI client for Neovim.

## Directory Structure

```
offline-pack/
├── apps/
│   ├── global/          # GNU Global toolset
│   ├── neovide/         # Neovim GUI
│   └── neovim/          # Neovim core editor
├── config/nvim/         # Neovim config (init.lua + modules)
├── data/nvim-data/      # Offline data: plugins, treesitter queries & revisions, mason registry
├── data/parsers/        # treesitter parsers, split by platform (linux/, windows/, 18 each)
├── tools/
│   ├── fetch-linux.sh   # Fetch/build Linux binaries (nvim/neovide/global)
│   └── fetch-plugins.sh # Download all plugins pinned in nvim-pack-lock.json
├── deploy.sh            # One-click Linux deployment
├── deploy.ps1           # One-click Windows deployment
└── neovide-config.toml  # Neovide config (font, etc.)
```

## Key Features

- **Fully Offline Capable**: plugins, parsers and dependencies are bundled in the repo; no network needed at deploy time
- **Portable Design**: can be copied directly to USB devices or used on different computers
- **Integrated Development Environment**: editor, completion, LSP and tagging out of the box
- **Cross-Platform Support**: Linux (deploy.sh) and Windows (deploy.ps1)

## Quick Start (Linux)

Run the `fetch` scripts once on a networked machine; afterwards the pack works fully offline:

```bash
# 1. Fetch/build Linux binaries (nvim, neovide, GNU global)
#    already-installed components are skipped
./tools/fetch-linux.sh

# 2. Download all plugins pinned in nvim-pack-lock.json (skips if present)
./tools/fetch-plugins.sh

# 3. Deploy to this machine (~/.config, ~/.local/share, ~/.local/bin)
./deploy.sh
```

After deployment, open a new terminal:

```bash
nvim        # or launch the GUI with: neovide
```

> Tip: if nvim is already installed on the system, both `fetch-linux.sh` and `deploy.sh` skip nvim download/deployment and use the system version.

## Offline Deployment

Copy the whole repository to an offline machine, then simply run `./deploy.sh` (Linux) or `deploy.ps1` (Windows). All plugins and treesitter parsers are already bundled in `data/`.

> Treesitter parsers are platform-specific binaries (ELF `.so` on Linux, PE32+ DLL on Windows),
> stored in `data/parsers/{linux,windows}/`. The deploy script automatically copies the matching
> 18 parsers for the current platform into `site/parser/` — no extra configuration needed.

## GNU Global (gtags) Code Indexing

gtags provides "no-compile, plain-text" full-project indexing: it generates three database files
`GTAGS / GRTAGS / GPATH` in the project root, so definitions and references can be searched even in
files that are not open. It covers cases where LSP cannot help (no compile_commands.json,
cross-directory, C projects, etc.).

### 1. Generate / Refresh Index

From the project root, start nvim/neovide and run:

```
:GlobalUpdateTags
```

- Generates the full index on first run; increments afterwards.
- Re-run `:GlobalUpdateTags` after modifying code, otherwise results may be stale.

Or generate from the command line:

```bash
cd <project-root>
gtags          # first generation
global -u      # incremental update
```

> On Linux, `gtags/global` are compiled to `~/.local/bin/` by `tools/fetch-linux.sh`.

### 2. Verify from the Command Line

```bash
global -d -x <symbol>   # find definitions
global -r -x <symbol>   # find references
```

### 3. Manage Multiple Projects

```vim
:GlobalAddProject <path>   " add another project (auto-generates GTAGS, or reuses existing)
:GlobalRemoveProject <n>   " remove a project by its number
:GlobalShowProjects        " show current / other projects
:GlobalAddKernelHeaders    " add kernel header directory (Linux)
:GlobalAddLibcHeader       " add libc header directory
:Global                    " open command menu (pick any lookup action)
```

## Code Navigation Shortcuts

Place the cursor on a symbol, then:

| Key | Function |
|---|---|
| `<space>ld` | Smart definition jump: LSP first, auto-fallback to full-project gtags |
| `<space>lr` | Smart reference jump: LSP first, auto-fallback to full-project gtags |
| `<space>gs` | gtags full-project fuzzy symbol search (Telescope, e.g. `NFC_`, `Init`) |
| `gd` / `gD` / `gi` / `gr` | LSP definition / declaration / implementation / references |
| `<C-leftmouse>` | Ctrl+click: definition jump (LSP → gtags) |
| `<M-leftmouse>` | Alt+click: reference jump |
| Mouse back / forward button | Jump history back (`<C-o>`) / forward (`<C-i>`) |

> Smart jump logic: ask LSP first (most accurate with a compile db); if there is no
> result within 2 seconds, automatically fall back to gtags for cross-file search.

## Usage Instructions

For specific usage instructions, please refer to the official documentation for each component:
- [GNU Global Documentation](https://www.gnu.org/software/global/)
- [Neovim Documentation](https://neovim.io/doc/)
- [Neovide Documentation](https://github.com/neovide/neovide)

## License

This project includes multiple components, each adopting different open source licenses. Please refer to the LICENSE file and the LICENSE files of each component for specific license information.