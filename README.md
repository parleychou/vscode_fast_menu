# Add VS Code and Kiro to Windows Context Menu

This script adds both "Open with VS Code" and "Open with Kiro" options to Windows Explorer context menu.

## Features

- **Right-click on folder background**: Open VS Code or Kiro in current folder (equivalent to `code .` or `kiro .`)
- **Right-click on selected folder**: Open the selected folder with VS Code or Kiro
- **Right-click on selected file**: Open the selected file with VS Code or Kiro

## Usage

### Installation

1. Double-click `add-vscode-kiro-context-menu.reg`
2. Click "Yes" to confirm adding to registry

### Uninstallation

1. Double-click `remove-vscode-kiro-context-menu.reg`
2. Click "Yes" to confirm removing from registry

## Notes

- If your installation paths are different, modify the paths in the `.reg` file
- Common VS Code installation paths:
  - `C:\Users\YourUsername\AppData\Local\Programs\Microsoft VS Code\Code.exe` (User installation)
  - `C:\Program Files\Microsoft VS Code\Code.exe` (System installation)
- Common Kiro installation paths:
  - `C:\Users\YourUsername\AppData\Local\Programs\Kiro\Kiro.exe` (User installation)
- Save the file after modification, then double-click to run

## How to Find Installation Paths

In Command Prompt:
```cmd
where code
where kiro
```

Or in PowerShell:
```powershell
(Get-Command code).Source
(Get-Command kiro).Source
```
