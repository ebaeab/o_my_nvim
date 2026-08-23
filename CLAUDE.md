# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A portable offline development toolkit: a full Neovim environment (Neovim + Neovide + GNU Global + 15 bundled plugins + clangd/pyright LSP + 18 treesitter parsers + CJK/Nerd fonts) that deploys to air-gapped machines. Supports Linux (x86_64, arm64) and Windows. All project docs are in Chinese (`README.md`, `docs/`, `config/nvim/README.md`); `README.en.md` is an English translation.

## The two-phase model (the core concept)

The repo is both the **packaging machine** (online) and the **deploy artifact** (offline):

1. **Build phase (online, one-time):** `tools/fetch-*.sh` scripts download binaries/fonts/plugins/parsers into `apps/` and `data/`. All platform binaries are **committed** — Linux x86_64 **and** arm64 under `apps/linux/<arch>/`, Windows under `apps/{nvim,neovide,global}/` — so a fresh clone deploys offline out of the box on either arch. Fetch scripts run only to bump versions.
2. **Deploy phase (offline):** copy the repo to the target machine, run `deploy.sh` (Linux) or `deploy.cmd`/`deploy.ps1` (Windows). The script copies everything into XDG dirs (`~/.config/nvim`, `~/.local/share/nvim`, `~/.local/bin`, `~/.local/share/fonts`) and **mutates the deployed copy only** — the repo files are never modified.

## Commands

There is no build system, linter, or test suite. "Building" = running fetch scripts; "testing" = deploying and launching.

### Packaging machine (online) — run from repo root

```bash
./tools/fetch-linux.sh                    # both arches into apps/linux/<arch>/; default = host arch, LINUX_ARCH=arm64 to cross-build (needs gcc-aarch64-linux-gnu + arm64 ncurses in the sysroot, else global degrades to no gtags-cscope)
./tools/fetch-clangd.sh                   # clangd per-platform (only when updating versions)
./tools/fetch-fonts.sh                    # Sarasa + JetBrainsMono Nerd Font (needs p7zip)
./tools/fetch-plugins.sh                  # 15 plugins pinned by config/nvim/nvim-pack-lock.json
./tools/fetch-parsers.sh linux            # treesitter .so, native x86_64 (needs tree-sitter CLI ≥0.24)
./tools/fetch-parsers.sh linux-arm64 aarch64-linux-gnu-gcc   # cross-compile (needs gcc-aarch64-linux-gnu)
./tools/gen-pua-fallback.sh [-F font] [out]   # per-codepoint fontconfig fallback rule (see docs/nerd-font-icons.md)
```

All fetch scripts share `tools/_common.sh` (sourced): it parses the `-f` flag (force full re-execution) and provides the `dl()` helper (ghfast.top GitHub mirror first, direct fallback) and `skip()` artifact detection. **Every step is re-run safe**: a step whose output artifact already exists (`apps/linux/nvim/bin/nvim`, a plugin's `lua/` dir, clangd binary, font TTF, parser `.so` + rev stamp) is skipped; `-f` clears the artifact and re-executes. `fetch-parsers.sh` additionally stamps each built parser with its pinned grammar revision (`.<lang>.rev` next to the `.so`), so bumping `parser-info/*.revision` rebuilds only the affected parsers. Note `gen-pua-fallback.sh` is standalone (no lib), its first positional is the **output** file (skipped if present unless `-f`), `-F` overrides the font.

### Target machine (offline)

```bash
./deploy.sh                               # Linux: 8 steps, arch-aware (x86_64 vs aarch64)
# Windows: double-click deploy.cmd (wraps deploy.ps1)
nvim --headless +qa                       # first-run smoke test in a NEW terminal
neovide                                   # GUI (mouse side buttons only work here, not in terminals)
```

### Verification helpers

```bash
fc-match "monospace:charset=ebc6"         # icon codepoint should hit JetBrainsMono (see docs/nerd-font-icons.md)
fc-query --format '%{charset}' <font.ttf> | grep -i ebc6   # authoritative charset check
global -d -x <symbol>                     # gtags definition query from a project root
```

## Architecture

### Directory layout

- `apps/` — program binaries, all committed: `linux/` (Linux nvim full tree + neovide + GNU global, split into `x86_64/` and `arm64/`), `nvim/` (Windows nvim distro), `neovide/` (Windows GUI), `global/` (Windows GNU Global)
- `config/nvim/` — the Neovim config; this is the real code in the repo
- `config/fontconfig/99-offline-pack-icons.conf` — fontconfig fallback rule template for terminals (install to `/etc/fonts/conf.d/` with root)
- `data/nvim-data/` — deployed verbatim to `~/.local/share/nvim`: plugins in `site/pack/core/opt/`, treesitter `parser-info/*.revision` pins, `mason/{bin,packages,registries}`
- `data/clangd/` — clangd binaries: `linux-x86_64/`, `linux-arm64/` (self-contained, own headers), `windows/`; x86_64/Windows share `lib/clang/22/` builtin headers
- `data/parsers/` — precompiled treesitter parsers per platform (`linux/`, `linux-arm64/`, `windows/`; Windows files are PE DLLs with a `.so` extension — normal)
- `data/fonts/` — Sarasa Term SC (×10, CJK + **subset** of Nerd icons) + JetBrainsMono Nerd Font (×4, **full** icon set)
- `tools/` — online fetch scripts; `docs/` — troubleshooting guides

### Config loading order (config/nvim/init.lua)

`init.lua` requires modules in a fixed order — ordering matters:

1. `options.lua` → `plugins.lua` (declares plugins via built-in `vim.pack.add()`) → `colorscheme.lua` → `treesitter.lua` → ... → `lsp.lua` → `blink.lua` → `patch_global.lua` → `global.lua`

`patch_global.lua` **must load before** `global.lua`: it patches the `nvim-global` plugin source on Windows (rewrites hardcoded `2>/dev/null` → `2>NUL`, since cmd.exe lacks `/dev/null`). It re-patches on every startup, so plugin updates are healed automatically.

### Plugins and the lockfile

Plugins are pinned by commit hash in `config/nvim/nvim-pack-lock.json` (schema: `plugins[name].{src, rev}`), fetched by `tools/fetch-plugins.sh` into `data/nvim-data/site/pack/core/opt/<name>/`. `plugins.lua` declares the same list as URLs with `vim.pack.add()`. **Adding a plugin requires updating both files** — the lockfile is what makes offline deployment work. Parser grammar revisions are pinned separately in `data/nvim-data/site/parser-info/*.revision` and must match the bundled nvim-treesitter plugin; `fetch-parsers.sh` resolves repo locations by parsing `nvim-treesitter/lua/nvim-treesitter/parsers.lua`. The bundled plugin copies have their upstream `tests/` directories stripped on purpose (never loaded at runtime); a plugin bump in the lockfile followed by `fetch-plugins.sh` re-downloads the full archive, restoring them.

### LSP: preinstalled, not configured to install

`mason.lua` deliberately sets `ensure_installed = {}` and `automatic_enable = true`. LSP servers live in `data/nvim-data/mason/bin/` (pyright wrapper scripts + full npm package in `mason/packages/pyright`; clangd copied there by deploy.sh) — mason auto-prepends `mason/bin` to PATH. `lsp.lua` just calls `vim.lsp.enable('clangd')` / `vim.lsp.enable('pyright')`. `:Mason` can browse the bundled registry but **installing new packages requires network** (a known limitation).

### Smart navigation: LSP first, gtags fallback (config/nvim/lua/config/global.lua)

`<leader>ld` / `<leader>lr` run `smart_definition` / `smart_references`: sync LSP request with a 2000ms timeout; if the result is empty (e.g. no `compile_commands.json`), fall back to gtags project-wide search. The LSP probe **must** use `vim.lsp.util.make_position_params(0, client.offset_encoding)` per client — passing a static params table gets rejected by the server and everything falls back to gtags. Keymaps in `lsp.lua` (`gd`, `K`, `gr`...) are pure LSP with no fallback.

### treesitter: precompiled, made offline-safe at deploy

`treesitter.lua` in the repo contains an online `install(parsers):wait(300000)` block with `vim.env.CC = 'gcc'` (gcc is mandatory — Windows defaults to MSVC `cl.exe` which fails). **deploy.sh strips this block from the deployed copy** (sed on the `local parsers = {` … `wait` lines in `$XDG_CONFIG/nvim/...`), since the parsers are already bundled. The repo copy keeps the online block so a networked machine can still self-provision.

### Fonts and icons

nvim plugins emit Nerd Font PUA codepoints (U+E000–U+F8FF). Sarasa Term SC only embeds a small icon subset — the full icon set comes from JetBrainsMono Nerd Font as the fallback. Terminal icon rendering is the messiest subsystem: alacritty has no fallback config key and ignores user-level charset rules (its fontconfig chain request has no charset); the fix is the system-level `99-offline-pack-icons.conf` (`mode="assign_replace"` is required, `assign` only appends). ghostty has no `font-family-fallback` option and needs the rule to cover its `JetBrains Mono` request family. Full details in `docs/nerd-font-icons.md`; `tools/gen-pua-fallback.sh` generates per-codepoint rules for apps that do honor charset tests.

## Gotchas

- `deploy.sh` skips nvim if one is already on PATH (only config/data get deployed); the deploy script symlinks the full nvim tree into `~/.local/bin` because nvim resolves its runtime relative to the real binary path — copying only the binary breaks `vim.pack`/`syntax.vim`.
- Linux arm64 has no official neovide build (skipped with a warning) and no clangd standalone build — it uses LLVM 19.1.7's aarch64 tarball (clangd 19.1.7, self-bundled headers), while x86_64/Windows get clangd 22.1.6.
- GNU global is built from source by `fetch-linux.sh`. The curses probe checks header **and** link (a header-only probe passes while the arm64 lib is missing — host headers leak into the cross include path — and then fails at make time with "cannot find -lncurses"). Missing/unusable curses degrade to `--disable-gtagscscope` with a hint. For the arm64 cross-build the sysroot ncurses came from ports.ubuntu.com debs (`libncurses-dev`/`libncurses6`/`libtinfo6` `_arm64.deb`) extracted into `/usr/aarch64-linux-gnu/{include,lib}` — done on the packaging machine, not encoded in the script.
- gtags indexes are static snapshots — after editing code, users must re-run `:GlobalUpdateTags`, otherwise results are stale.
- `deploy.sh` picks `apps/linux/<arch>/` by `uname -m` (override with `LINUX_ARCH`); arm64 has no official neovide build so that step warns. Both arches are committed, so no on-target fetch is ever needed.
