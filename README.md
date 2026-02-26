# Windows Context Menu Manager

一个可配置的 Windows 右键菜单管理器，支持添加自定义文件夹快速访问选项。

## 功能特性

### 快速访问文件夹
- **右键桌面或文件夹空白处**：显示配置的常用文件夹列表，快速打开
- **支持自定义配置**：通过 `config.json` 配置要显示的文件夹和别名

### 传统功能（已废弃）
> 早期版本支持添加 VS Code 和 Kiro 到右键菜单，该功能已不再维护。

## 使用方法

### 安装

1. 以管理员身份运行 PowerShell
2. 执行：`.\manage.ps1 install`

### 卸载

1. 以管理员身份运行 PowerShell
2. 执行：`.\manage.ps1 uninstall`

### 更新配置

修改 `config.json` 后，执行：
```powershell
.\manage.ps1 update
```

### 查看状态

```powershell
.\manage.ps1 status
```

## 配置文件 (config.json)

```json
{
  "menuName": "打开常用文件夹",
  "menuIcon": "shell32.dll,3",
  "items": [
    {
      "alias": "文件夹别名",
      "path": "文件夹路径"
    }
  ]
}
```

### 配置说明

| 字段 | 说明 |
|------|------|
| `menuName` | 右键菜单显示的名称 |
| `menuIcon` | 菜单图标（可选，默认 `shell32.dll,3`） |
| `items` | 文件夹列表 |
| `items[].alias` | 文件夹显示的别名 |
| `items[].path` | 文件夹的实际路径 |

### 示例配置

```json
{
  "menuName": "快速访问",
  "menuIcon": "imageres.dll,1",
  "items": [
    {
      "alias": "工作项目",
      "path": "E:\\Projects"
    },
    {
      "alias": "下载",
      "path": "C:\\Users\\YourName\\Downloads"
    },
    {
      "alias": "桌面",
      "path": "C:\\Users\\YourName\\Desktop"
    }
  ]
}
```

## 可用图标

Windows 系统提供多种图标选择：
- `shell32.dll,3` - 默认文件夹图标
- `imageres.dll,1` - 蓝色文件夹图标
- `imageres.dll,2` - 黄色文件夹图标
- 更多图标可通过系统 DLL 文件查找

## 管理命令

| 命令 | 说明 |
|------|------|
| `.\manage.ps1 install` | 安装/注册右键菜单 |
| `.\manage.ps1 uninstall` | 卸载/移除右键菜单 |
| `.\manage.ps1 update` | 更新配置（先卸载再安装） |
| `.\manage.ps1 status` | 查看当前状态和配置 |
| `.\manage.ps1 help` | 显示帮助信息 |

## 注意事项

- 必须以**管理员身份**运行 PowerShell
- 修改配置后需要运行 `update` 命令才能生效
- 如果菜单没有立即显示，可以尝试重启资源管理器：
  ```powershell
  taskkill /f /im explorer.exe && Start-Process explorer
  ```

## 许可证

MIT
