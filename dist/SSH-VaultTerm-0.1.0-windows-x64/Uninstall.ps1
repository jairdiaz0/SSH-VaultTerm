#requires -Version 5.1
<#
.SYNOPSIS
  Uninstalls SSH-VaultTerm for the current user.

.DESCRIPTION
  Removes the program files, the Start Menu and Desktop shortcuts and the
  HKCU uninstall entry. Your connections and encrypted databases under
  %APPDATA% are intentionally left untouched.
#>
$ErrorActionPreference = 'SilentlyContinue'

$AppName = 'SSH-VaultTerm'
$AppId   = 'SSH-VaultTerm'
$targetDir = Join-Path $env:LOCALAPPDATA ("Programs\" + $AppName)

Get-Process -Name 'ssh_vault_term' | Stop-Process -Force
Start-Sleep -Milliseconds 400

Remove-Item (Join-Path ([Environment]::GetFolderPath('Programs')) "$AppName.lnk") -Force
Remove-Item (Join-Path ([Environment]::GetFolderPath('Desktop')) "$AppName.lnk") -Force
Remove-Item ("HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$AppId") -Recurse -Force

# The running script lives inside $targetDir, so delete the folder from a
# detached cmd after this process exits.
$cmd = '/c ping -n 3 127.0.0.1 >nul & rmdir /s /q "' + $targetDir + '"'
Start-Process -FilePath $env:ComSpec -ArgumentList $cmd -WindowStyle Hidden

Write-Host "$AppName uninstalled. Your data under %APPDATA% was kept."
