SSH-VaultTerm 0.1.0 — Windows (x64)
====================================

Local-first SSH and SFTP client.

INSTALL (no administrator rights needed)
----------------------------------------
Option A — double-click:
  1. Right-click "Install.ps1" -> "Run with PowerShell".
     If Windows blocks it, open PowerShell in this folder and run:
       powershell -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1

Option B — command line:
       powershell -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1

The installer copies the app to %LOCALAPPDATA%\Programs\SSH-VaultTerm,
creates Start Menu and Desktop shortcuts and adds an entry to
"Apps & features".

PORTABLE USE (no install)
-------------------------
Run app\ssh_vault_term.exe directly. The "app" folder is self-contained;
you can copy it anywhere.

UNINSTALL
---------
  * From "Apps & features" -> SSH-VaultTerm -> Uninstall, or
  * Run %LOCALAPPDATA%\Programs\SSH-VaultTerm\Uninstall.ps1

Your connections and encrypted databases under %APPDATA% are kept on
uninstall. Delete them manually if you want a clean wipe.

NOTES
-----
This build is unsigned. Windows SmartScreen may warn on first run; choose
"More info" -> "Run anyway" if you trust the source. For a signed,
single-EXE installer, compile installer\ssh_vault_term.iss with Inno Setup.
