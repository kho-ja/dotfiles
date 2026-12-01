# Puts the machine back on YASB 2.0.9 with the chezmoi-managed config.
# Run from an elevated shell (the MSI install needs admin).
$ErrorActionPreference = "Stop"

$rollbackMsi = Join-Path $env:TEMP "opencode\yasb-2.0.9-x64-rollback.msi"
if (-not (Test-Path $rollbackMsi)) { throw "rollback MSI missing: $rollbackMsi" }

Get-Process yasb -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 800

$p = Start-Process msiexec.exe -ArgumentList "/i", $rollbackMsi, "/qn", "/norestart" -Verb RunAs -Wait -PassThru
"msi exit code: $($p.ExitCode)"

# Undo the experiment's side effects.
Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name YASB -Value 'C:\Program Files\YASB\yasb.exe'
Enable-ScheduledTask -TaskName RestartYasb | Out-Null

# Restore the config chezmoi owns.
chezmoi apply --force
Start-Process "C:\Program Files\YASB\yasb.exe" -WindowStyle Hidden
"rolled back - run 'yasbc --version' or 'yasb --version' to confirm 2.0.9"
