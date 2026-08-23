# Offline Pack - Offline Development Toolkit

A portable offline development toolkit: Neovim + Neovide + GNU Global with all plugins,
LSP servers and treesitter parsers bundled. Deploy it on machines without network access
and get a ready-to-use editing environment. Supports Linux and Windows.

## Directory Layout

```
portable-nvim-kit/
├── apps/                      # Editor binaries per platform
│   ├── linux/                 #   Linux binaries (x86_64 + arm64) —— committed; refresh via fetch-linux.sh
│   ├── nvim/                  #   Neovim (Windows) —— committed
│   ├── neovide/               #   Neovide GUI (Windows exe) —— committed
│   └── global/                #   GNU Global (Windows) —— committed
├── config/
│   └── nvim/                  # Neovim configuration
│       ├── init.lua           #   Entry point: loads modules below in order
│       └── lua/config/
│           ├── options.lua        # Basic options
│           ├── plugins.lua        # Plugin manifest (vim.pack.add)
│           ├── colorscheme.lua    # tokyonight colorscheme
│           ├── treesitter.lua     # Syntax highlighting (parsers pre-installed offline)
│           ├── lualine.lua        # Status line
│           ├── nvimtree.lua       # File tree
│           ├── telescope.lua      # Fuzzy finder
│           ├── snacks.lua         # Dashboard / start screen
│           ├── toggleterm.lua     # Built-in terminal
│           ├── blink.lua          # Completion engine
│           ├── mason.lua          # LSP package manager (offline: registry read-only)
│           ├── lsp.lua            # LSP enablement & keys (clangd / pyright)
│           ├── global.lua         # GNU Global integration (smart jump: LSP → gtags fallback)
│           └── patch_global.lua   # Global patches
├── data/
│   ├── nvim-data/             # Copied to ~/.local/share/nvim on deploy
│   │   ├── site/pack/core/opt/    # All 15 plugin sources (offline)
│   │   ├── site/parser-info/      # Parser metadata
│   │   ├── mason/bin/             # Preinstalled tools: pyright wrappers (clangd lives in data/clangd/)
│   │   ├── mason/packages/pyright/# Full pyright npm package (zero external deps)
│   │   └── mason/registries/      # Mason registry (for :Mason browsing; installing still needs network)
│   ├── clangd/                # clangd binaries + builtin headers, split by platform/arch
│   │   ├── linux-x86_64/          #   clangd 22.1.6 (ELF x86_64)
│   │   ├── linux-arm64/           #   clangd 19.1.7 + lib/clang/19 (ELF aarch64)
│   │   ├── windows/               #   clangd 22.1.6 (PE exe)
│   │   └── lib/clang/22/          #   clang 22 builtin headers (shared by x86_64/Windows)
│   ├── fonts/                 # Sarasa Term SC ×10 (CJK, few Nerd symbols) + JetBrainsMono Nerd Font ×4 (full Nerd icons, fallback)
│   └── parsers/               # treesitter parser binaries, split by platform/arch
│       ├── linux/                 #   Linux x86_64 (ELF .so × 18)
│       ├── linux-arm64/           #   Linux arm64 (ELF .so × 18)
│       └── windows/               #   PE DLLs (.so extension) × 18
├── tools/
│   ├── fetch-linux.sh         # [ONLINE] fetch Linux nvim/neovide/global → apps/linux/
│   ├── fetch-clangd.sh        # [ONLINE] download clangd per platform → data/clangd/
│   ├── fetch-fonts.sh         # [ONLINE] download Sarasa Term SC + JetBrainsMono Nerd Font → data/fonts/
│   ├── fetch-plugins.sh       # [ONLINE] download plugins per nvim-pack-lock.json → data/nvim-data/
│   └── fetch-parsers.sh       # [ONLINE] build treesitter parsers (linux / linux-arm64, cross-compile)
├── deploy.sh                  # [OFFLINE] one-shot deploy for Linux
├── deploy.ps1                 # [OFFLINE] one-shot deploy for Windows (PowerShell)
├── deploy.cmd                 # [OFFLINE] Windows double-click entry (wraps deploy.ps1)
├── config/fontconfig/         # terminal icon fallback rule template (Nerd Font, see docs/)
├── docs/                      # troubleshooting & usage guides
└── neovide-config.toml        # Neovide config (font etc.)
```

## System Requirements

| Environment | Requirements |
|------|------|
| Build machine (online, Linux) | bash, curl, tar, python3, 7z (p7zip, for fetch-fonts) |
| Linux target | bash (no other hard dependency) |
| Windows target | PowerShell 5.1+ (built into Win10+); cmd for double-click deploy |
| Python language server | **Node.js ≥ 14 preinstalled on target** (required by pyright) |
| C/C++ language server | None (clangd is bundled) |

## Deployment & Script Order

### Scenario A: Building the offline pack (networked machine, once)

```
Step ① (Linux only): ./tools/fetch-linux.sh
Step ② (when clangd changes): ./tools/fetch-clangd.sh
Step ③ (when fonts change): ./tools/fetch-fonts.sh
Step ④ (when plugins change): ./tools/fetch-plugins.sh
```

> All fetch scripts are re-runnable: a step whose artifact already exists
> (e.g. `apps/linux/nvim/bin/nvim`, a plugin's `lua/` dir, a parser's rev
> stamp) is skipped on the next run; `-f` forces a full re-execution.
> Bumping a pinned `parser-info/*.revision` makes `fetch-parsers.sh`
> rebuild only the affected parsers.

clangd is already committed under `data/clangd/` — normally no need to re-run `fetch-clangd.sh`; use it only to bump versions or when bootstrapping from scratch.

| Platform | Order | Notes |
|------|------|------|
| Linux x86_64 | `fetch-plugins.sh` (default) | nvim/neovide/global binaries are committed under `apps/linux/x86_64/`; run `fetch-linux.sh` only to bump versions |
| Linux arm64 | `fetch-plugins.sh` (default) | arm64 nvim/global (with gtags-cscope) are committed under `apps/linux/arm64/`; neovide has no official arm64 build — deploy skips it with a hint to use a terminal nvim |
| Windows | no fetch needed | All Windows binaries are already committed |

> The arm64 GNU global is cross-compiled (`sudo apt install gcc-aarch64-linux-gnu`) and needs
> arm64 ncurses dev libraries in the cross sysroot — if missing, `fetch-linux.sh` degrades to a
> build without gtags-cscope and prints a hint (download `libncurses-dev`/`libncurses6`/`libtinfo6`
> `_arm64.deb` from ports.ubuntu.com and extract them into the sysroot for full support).

Parsers (optional, run once on a networked machine):

```bash
./tools/fetch-parsers.sh linux          # native x86_64 build
./tools/fetch-parsers.sh linux-arm64 aarch64-linux-gnu-gcc   # cross-compile arm64
```

> Cross-compiling requires `sudo apt install gcc-aarch64-linux-gnu`.

### Scenario B: Deploying on target (offline)

Copy the whole repository to the target machine (USB/intranet), then run:

| Platform | Command | Effect |
|------|------|------|
| Linux | `./deploy.sh` | full nvim tree→`~/.local/nvim` (symlinked to `~/.local/bin/nvim`), neovide/global→`~/.local/bin`, config→`~/.config/nvim`, data→`~/.local/share/nvim`, fonts→`~/.local/share/fonts`, Linux parsers→`site/parser/`, strips the treesitter network-download block |
| Windows | double-click `deploy.cmd` (or run deploy.ps1 with PowerShell) | Same for Windows paths; copies Windows parsers automatically |

Open a NEW terminal afterwards and run `nvim` or `neovide`.

> Notes:
> - If nvim already exists system-wide, deploy skips the editor binary and only deploys config/data.
> - Linux program binaries are picked by target arch from `apps/linux/{x86_64,arm64}/` (via `uname -m`, override with `LINUX_ARCH`); arm64 has no official neovide — deploy skips it with a hint.
> - treesitter parsers are platform-specific; scripts pick `data/parsers/{linux,linux-arm64,windows}/` automatically (x86_64 vs arm64 auto-detected).
> - `mason/bin` is prepended to PATH by mason itself — clangd/pyright need zero manual setup.

## Supported Languages

| Capability | Languages |
|------|------|
| LSP (completion/diagnostics/navigation/rename) | C / C++ / Objective-C (clangd: 22.1.6 on x86_64/Windows, 19.1.7 on arm64), Python (pyright 1.1.413) |
| treesitter highlight/indent (18 parsers) | bash, c, cpp, css, go, html, javascript, json, lua, markdown, markdown_inline, python, query, rust, typescript, vim, vimdoc, yaml |
| gtags symbol index (fallback when LSP absent) | mainly C/C++ (GNU Global native support) |

## Key Mappings

Leader key is `<space>`.

### Smart navigation (LSP first → gtags fallback)

| Keys | Action |
|---|---|
| `<space>ld` | Jump to definition (falls back to project-wide gtags if LSP yields nothing) |
| `<space>lr` | List references (same strategy) |
| `<space>gs` | Project-wide fuzzy symbol search via gtags (Telescope) |
| `<C-leftmouse>` | Definition jump (LSP → gtags) |
| `<M-leftmouse>` | Reference jump |
| Mouse side buttons back/forward | Jump history `<C-o>` / `<C-i>` |

### LSP (active when a language server attaches; same for C and Python)

| Keys | Action |
|---|---|
| `gd` / `gD` / `gi` | definition / declaration / implementation |
| `gr` | references (pure LSP, no fallback) |
| `K` | hover documentation |
| `<leader>rn` | rename |
| `<leader>ca` | code action |
| `<leader>li` / `<leader>lt` | implementations / type definitions (Telescope) |
| `<leader>ls` / `<leader>lw` | document symbols / workspace symbols (Telescope) |
| `[d` / `]d` | previous / next diagnostic |
| `<leader>dl` | diagnostic details float |

### Files & Search

| Keys | Action |
|---|---|
| `<leader>e` | Toggle file tree (NvimTree) |
| `<leader>ff` | Find files by name |
| `<leader>fg` | Live grep across project |
| `<leader>fb` / `<leader>fr` | Buffers / recent files |
| `<leader>fh` | Help tags |

### Terminal (toggleterm)

| Keys | Action |
|---|---|
| `<C-\>` | Toggle terminal (normal & insert mode) |
| `<leader>tf` / `<leader>th` / `<leader>tv` | floating / horizontal / vertical terminal |

### Dashboard (snacks)

`f` open file · `e` open directory · `n` new file · `d` new directory · `r` recent files · `q` quit

## Maintaining gtags Index

Run `:GlobalUpdateTags` inside nvim at your project root to create/update the index;
re-run it after code changes or results will be stale. Multi-project management:

```vim
:GlobalAddProject <path>    " register another project
:GlobalShowProjects         " list projects
:Global                     " open command menu
```

CLI check: `global -d -x <symbol>` (definitions), `global -r -x <symbol>` (references).

## Known Limitations

- The Mason UI can browse the registry, but installing new packages requires network;
  clangd/pyright are preinstalled and unaffected.
- Adding a plugin requires re-running `tools/fetch-plugins.sh` on a networked machine
  and committing the updated `nvim-pack-lock.json`.
- The bundled plugins have their upstream `tests/` directories stripped (test code and
  fixtures, never loaded at runtime; saves ~21M). A plugin version bump (lockfile rev
  change) followed by `fetch-plugins.sh` brings back the full source tree — strip again
  if desired.
- Windows treesitter parsers use the `.so` extension while being PE DLLs; Neovim does not
  care about the extension when loading — this is expected.
- clangd on Linux arm64 is 19.1.7: the clangd standalone repo has no arm64 build, and LLVM 20+
  only ships ~1.7GB full packages, so arm64 uses the lightweight LLVM 19.1.7 aarch64 release
  (reproducible via `tools/fetch-clangd.sh`).

## Documentation

Upstream docs:
- [Neovim](https://neovim.io/doc/) · [Neovide](https://github.com/neovide/neovide) · [GNU Global](https://www.gnu.org/software/global/) · [clangd](https://clangd.llvm.org/) · [pyright](https://github.com/microsoft/pyright)

## License

This project bundles multiple components under different open-source licenses.
See the LICENSE file and each component's LICENSE for details.
