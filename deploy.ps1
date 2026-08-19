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

Write-Host "[1/6] Neovim -> $dest\scoop\apps\neovim\current"
Copy-Tree "$pack\apps\nvim" "$dest\scoop\apps\neovim\current"

Write-Host "[2/6] Neovide -> $dest\scoop\apps\neovide\current"
Copy-Tree "$pack\apps\neovide" "$dest\scoop\apps\neovide\current"

Write-Host "[3/6] GNU global -> D:\tool\glo6612wb"
if (-not (Test-Path 'D:\tool')) { New-Item -ItemType Directory -Path 'D:\tool' -Force | Out-Null }
if (Test-Path -LiteralPath 'D:\tool\glo6612wb') { cmd /c "rd /s /q `"D:\tool\glo6612wb`"" 2>$null }
New-Item -ItemType Directory -Path 'D:\tool\glo6612wb' -Force | Out-Null
robocopy "$pack\apps\global" 'D:\tool\glo6612wb' /E /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed: global" }

Write-Host "[4/7] nvim config -> $local\nvim"
Copy-Tree "$pack\config\nvim" "$local\nvim"

Write-Host "[5/7] nvim-data -> $local\nvim-data"
Copy-Tree "$pack\data\nvim-data" "$local\nvim-data"

Write-Host "[6/7] treesitter parsers (windows) -> $local\nvim-data\site\parser"
$srcParsers = "$pack\data\parsers\windows"
if (Test-Path -LiteralPath $srcParsers) {
  New-Item -ItemType Directory -Path "$local\nvim-data\site\parser" -Force | Out-Null
  Copy-Item "$srcParsers\*.so" "$local\nvim-data\site\parser\" -Force
  $pcount = (Get-ChildItem "$srcParsers\*.so").Count
  Write-Host "    installed $pcount parsers"
} else {
  Write-Host "    WARN: no Windows treesitter parsers found, skipping"
}

Write-Host "[7/7] neovide config -> $roaming\neovide\config.toml"
New-Item -ItemType Directory -Path "$roaming\neovide" -Force | Out-Null
Copy-Item "$pack\neovide-config.toml" "$roaming\neovide\config.toml" -Force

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
$bins = @(
  "$dest\scoop\apps\neovim\current\bin",
  "$dest\scoop\apps\neovide\current",
  'D:\tool\glo6612wb\bin'
)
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
