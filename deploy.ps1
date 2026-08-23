$ErrorActionPreference = 'Stop'
$pack = $PSScriptRoot
$dest = $env:USERPROFILE
$local = $env:LOCALAPPDATA
$roaming = $env:APPDATA

function Copy-Tree($src, $dst) {
  if (-not (Test-Path -LiteralPath $src)) { throw "Source missing: $src" }
  $parent = Split-Path $dst -Parent
  if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
  robocopy $src $dst /E /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE): $src -> $dst" }
}

# Program trees land in ~\.local\ (mirroring the Linux layout). nvim needs its
# whole install tree (bin + lib + share/nvim/runtime) — it resolves the
# runtime relative to the real executable path. If nvim is already on PATH
# (e.g. a real scoop install), skip the editor binary like deploy.sh does;
# config/data are still deployed below.
$localDir = "$dest\.local"
$nvimDir = "$localDir\nvim"
$neovideDir = "$localDir\neovide"
$globalDir = "$localDir\global"

Write-Host "[1/9] Neovim -> $nvimDir"
if (Get-Command nvim -ErrorAction SilentlyContinue) {
  Write-Host "  nvim already installed at $((Get-Command nvim).Source), skipping"
  $nvimInstalled = $true
} else {
  if (Test-Path -LiteralPath $nvimDir) { Remove-Item -Recurse -Force $nvimDir }
  Copy-Tree "$pack\apps\nvim" $nvimDir
  $nvimInstalled = $false
}

Write-Host "[2/9] Neovide -> $neovideDir"
if (Test-Path -LiteralPath $neovideDir) { Remove-Item -Recurse -Force $neovideDir }
Copy-Tree "$pack\apps\neovide" $neovideDir

Write-Host "[3/9] GNU global -> $globalDir"
if (Test-Path -LiteralPath $globalDir) { Remove-Item -Recurse -Force $globalDir }
Copy-Tree "$pack\apps\global" $globalDir

Write-Host "[4/9] nvim config -> $local\nvim"
Copy-Tree "$pack\config\nvim" "$local\nvim"

Write-Host "[5/9] nvim-data -> $local\nvim-data"
Copy-Tree "$pack\data\nvim-data" "$local\nvim-data"

Write-Host "[6/9] treesitter parsers (windows) -> $local\nvim-data\site\parser"
$srcParsers = "$pack\data\parsers\windows"
if (Test-Path -LiteralPath $srcParsers) {
  New-Item -ItemType Directory -Path "$local\nvim-data\site\parser" -Force | Out-Null
  Copy-Item "$srcParsers\*.so" "$local\nvim-data\site\parser\" -Force
  $pcount = (Get-ChildItem "$srcParsers\*.so").Count
  Write-Host "    installed $pcount parsers"
} else {
  Write-Host "    WARN: no Windows treesitter parsers found, skipping"
}

Write-Host "[7/9] clangd (windows) -> $local\nvim-data\mason\bin"
$masonBin = "$local\nvim-data\mason\bin"
New-Item -ItemType Directory -Path $masonBin -Force | Out-Null
Remove-Item "$masonBin\clangd" -ErrorAction SilentlyContinue   # stale ELF from old deploys
Copy-Item "$pack\data\clangd\windows\clangd.exe" "$masonBin\clangd.exe" -Force
robocopy "$pack\data\clangd\lib\clang" "$local\nvim-data\mason\lib\clang" /E /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed: clangd builtin headers" }
Write-Host "    clangd.exe + builtin headers installed"

Write-Host "[8/9] neovide config -> $roaming\neovide\config.toml"
New-Item -ItemType Directory -Path "$roaming\neovide" -Force | Out-Null
Copy-Item "$pack\neovide-config.toml" "$roaming\neovide\config.toml" -Force

Write-Host "[9/9] fonts -> user fonts"
$fontDir = "$local\Microsoft\Windows\Fonts"
$fontFiles = Get-ChildItem "$pack\data\fonts\*.ttf" -ErrorAction SilentlyContinue
if ($fontFiles) {
  New-Item -ItemType Directory -Path $fontDir -Force | Out-Null
  Copy-Item $fontFiles.FullName $fontDir -Force
  # Register BOTH families per-user — without an HKCU entry a font in
  # %LOCALAPPDATA%\Microsoft\Windows\Fonts is never resolved by apps.
  # (JetBrainsMono Nerd Font carries the full Nerd icon set; without it the
  # fallback for lualine/nvim-tree/telescope icons silently dies.)
  $reg = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
  New-Item -Path $reg -Force | Out-Null
  foreach ($f in $fontFiles) {
    if ($f.BaseName -like 'SarasaTermSC-*') {
      $family = 'Sarasa Term SC'
      $style = $f.BaseName -replace '^SarasaTermSC-', ''
    } else {
      $family = 'JetBrainsMono Nerd Font'
      $style = $f.BaseName -replace '^JetBrainsMonoNerdFont-', ''
    }
    New-ItemProperty -Path $reg -Name "$family $style (TrueType)" -Value $f.Name -PropertyType String -Force | Out-Null
  }
  Write-Host "    fonts installed + registered ($($fontFiles.Count) TTFs)"
} else {
  Write-Host "    WARN: no fonts in data\fonts, skipping (icons will render as boxes)"
}

Write-Host "[+] Strip treesitter parser download block (offline-safe)"
$ts = "$local\nvim\lua\config\treesitter.lua"
if (Test-Path $ts) {
  $content = [System.IO.File]::ReadAllText($ts, [System.Text.Encoding]::UTF8)
  $new = [regex]::Replace($content, '(?m)^local parsers = \{[^\r\n]*(?:\r?\n[^\r\n]*)*?\r?\n\}\r?\nrequire\([^\r\n]*install\(parsers\)[^\r\n]*\r?\n', '')
  if ($new -ne $content) {
    [System.IO.File]::WriteAllText($ts, $new, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "    treesitter.lua: install block removed"
  } else {
    Write-Host "    treesitter.lua: no install block found (already offline-safe)"
  }
} else {
  Write-Host "    WARN: $ts not found"
}

Write-Host "[+] Add bin dirs to user PATH"
$bins = @()
if (-not $nvimInstalled) { $bins += "$nvimDir\bin" }
$bins += $neovideDir
$bins += "$globalDir\bin"
$cur = [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $cur) { $cur = '' }
$parts = @($cur.Split(';') | Where-Object { $_ -ne '' })
foreach ($b in $bins) {
  if ($parts -notcontains $b) { $parts += $b }
}
[Environment]::SetEnvironmentVariable('Path', ($parts -join ';'), 'User')
Write-Host "    PATH updated (restart terminal to take effect)"

Write-Host ""
Write-Host "==== DEPLOY DONE ===="
Write-Host "Open a NEW terminal, then run:"
Write-Host "  nvim --headless +qa"
Write-Host "  neovide"
