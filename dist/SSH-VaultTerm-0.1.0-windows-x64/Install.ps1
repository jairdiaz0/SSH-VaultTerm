#requires -Version 5.1
<#
.SYNOPSIS
  Per-user installer for SSH-VaultTerm (no administrator rights required).

.DESCRIPTION
  Copies the application into %LOCALAPPDATA%\Programs\SSH-VaultTerm, creates
  Start Menu and Desktop shortcuts and registers an entry under
  HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall so the app appears in
  "Apps & features". It never touches machine-wide locations and never asks for
  elevation.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1
#>
$ErrorActionPreference = 'Stop'

$AppName   = 'SSH-VaultTerm'
$AppId     = 'SSH-VaultTerm'
$Version   = '0.1.0'
$ExeName   = 'ssh_vault_term.exe'
$Publisher = 'SSH-VaultTerm'

$sourceDir = Join-Path $PSScriptRoot 'app'
$targetDir = Join-Path $env:LOCALAPPDATA ("Programs\" + $AppName)
$exePath   = Join-Path $targetDir $ExeName

if (-not (Test-Path (Join-Path $sourceDir $ExeName))) {
  Write-Error "Application files not found next to this script (expected app\$ExeName)."
  exit 1
}

Write-Host "Installing $AppName $Version for the current user..."
Write-Host "  Target: $targetDir"

# Stop a running copy so the binaries can be replaced.
$running = Get-Process -Name 'ssh_vault_term' -ErrorAction SilentlyContinue
if ($running) {
  Write-Warning 'SSH-VaultTerm is running and will be closed to finish the update.'
  $running | Stop-Process -Force
  Start-Sleep -Milliseconds 500
}

if (Test-Path $targetDir) {
  Remove-Item $targetDir -Recurse -Force
}
New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
Copy-Item -Path (Join-Path $sourceDir '*') -Destination $targetDir -Recurse -Force

# Shortcuts (Start Menu + Desktop).
$shell = New-Object -ComObject WScript.Shell
$shortcutPaths = @(
  (Join-Path ([Environment]::GetFolderPath('Programs')) "$AppName.lnk"),
  (Join-Path ([Environment]::GetFolderPath('Desktop')) "$AppName.lnk")
)
foreach ($lnk in $shortcutPaths) {
  $sc = $shell.CreateShortcut($lnk)
  $sc.TargetPath       = $exePath
  $sc.WorkingDirectory = $targetDir
  $sc.IconLocation     = $exePath
  $sc.Description      = 'Local-first SSH and SFTP client'
  $sc.Save()
}

# Uninstaller lives inside the install folder.
$uninstallerPath = Join-Path $targetDir 'Uninstall.ps1'
Copy-Item -Path (Join-Path $PSScriptRoot 'Uninstall.ps1') -Destination $uninstallerPath -Force

# Add/Remove Programs entry (per-user, HKCU).
$uninstallKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$AppId"
New-Item -Path $uninstallKey -Force | Out-Null
Set-ItemProperty -Path $uninstallKey -Name 'DisplayName'     -Value $AppName
Set-ItemProperty -Path $uninstallKey -Name 'DisplayVersion'  -Value $Version
Set-ItemProperty -Path $uninstallKey -Name 'Publisher'       -Value $Publisher
Set-ItemProperty -Path $uninstallKey -Name 'InstallLocation' -Value $targetDir
Set-ItemProperty -Path $uninstallKey -Name 'DisplayIcon'     -Value $exePath
Set-ItemProperty -Path $uninstallKey -Name 'UninstallString' -Value ('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + $uninstallerPath + '"')
Set-ItemProperty -Path $uninstallKey -Name 'NoModify' -Value 1 -Type DWord
Set-ItemProperty -Path $uninstallKey -Name 'NoRepair' -Value 1 -Type DWord

Write-Host "Installed. Launching $AppName..."
Start-Process -FilePath $exePath
