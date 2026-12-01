# Starts the YASB 3 dev build against the isolated config in this folder.
# Never touches ~/.config/yasb, so the chezmoi-managed 2.x config is untouched.
param([switch]$Restart)

$ErrorActionPreference = "Stop"
$configHome = Join-Path $PSScriptRoot "yasb3-frame"
$exe = "C:\Program Files\YASB\yasb.exe"

if (-not (Test-Path $exe)) { throw "YASB not installed at $exe" }

if ($Restart) { Get-Process yasb -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Milliseconds 800 }

$already = Get-Process yasb -ErrorAction SilentlyContinue
if ($already) { "yasb already running (pid $($already.Id)) - use -Restart to cycle it"; exit 0 }

$env:YASB_CONFIG_HOME = $configHome
Start-Process $exe -WindowStyle Hidden
"started with YASB_CONFIG_HOME=$configHome"
