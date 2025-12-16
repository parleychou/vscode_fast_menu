# Add VS Code to Windows Context Menu

This script adds "Open with VS Code" option to Windows Explorer context menu.

## Features

- **Right-click on folder background**: Open VS Code in current folder (equivalent to `code .`)
- **Right-click on selected folder**: Open the selected folder with VS Code
- **Right-click on selected file**: Open the selected file with VS Code

## Usage

### Installation

1. Double-click `add-vscode-context-menu.reg`
2. Click "Yes" to confirm adding to registry

### Uninstallation

1. Double-click `remove-vscode-context-menu.reg`
2. Click "Yes" to confirm removing from registry

## Notes

- If your VS Code installation path is different from `C:\Users\Venchy\AppData\Local\Programs\Microsoft VS Code\Code.exe`, modify the path in the `.reg` file
- Common installation paths:
  - `C:\Users\YourUsername\AppData\Local\Programs\Microsoft VS Code\Code.exe` (User installation)
  - `C:\Program Files\Microsoft VS Code\Code.exe` (System installation)
- Save the file after modification, then double-click to run

## How to Find VS Code Installation Path

In Command Prompt:
```cmd
where code
```

Or in PowerShell:
```powershell
(Get-Command code).Source
```
