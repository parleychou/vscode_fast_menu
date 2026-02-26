# Windows Context Menu Manager
# Actions: install / uninstall / update / status / help
# Must run as Administrator

param(
    [Parameter(Position=0)]
    [ValidateSet("install","uninstall","update","status","help")]
    [string]$Action = "help"
)

# ---------------------------------------------------------------
# Helper output functions
# ---------------------------------------------------------------
function Write-Col  { param([string]$t,[string]$c="White") Write-Host $t -ForegroundColor $c }
function Write-OK   { param([string]$t) Write-Col "  [OK] $t" "Green"  }
function Write-ERR  { param([string]$t) Write-Col "  [!!] $t" "Red"    }
function Write-INF  { param([string]$t) Write-Col "  [i]  $t" "Cyan"   }
function Write-WRN  { param([string]$t) Write-Col "  [?]  $t" "Yellow" }

# ---------------------------------------------------------------
# Check administrator privileges
# ---------------------------------------------------------------
function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p  = New-Object Security.Principal.WindowsPrincipal($id)
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# ---------------------------------------------------------------
# Read config.json
# ---------------------------------------------------------------
function Get-Cfg {
    $f = Join-Path $PSScriptRoot "config.json"
    if (-not (Test-Path -LiteralPath $f)) {
        Write-ERR "config.json not found: $f"
        exit 1
    }
    try {
        return Get-Content -LiteralPath $f -Encoding UTF8 | ConvertFrom-Json
    }
    catch {
        Write-ERR "config.json parse error: $_"
        exit 1
    }
}

# ---------------------------------------------------------------
# Validate config
# ---------------------------------------------------------------
function Test-Cfg {
    param($cfg)
    $ok = $true
    if ([string]::IsNullOrWhiteSpace($cfg.menuName)) {
        Write-ERR "menuName is empty"
        $ok = $false
    }
    if ($null -eq $cfg.items -or $cfg.items.Count -eq 0) {
        Write-ERR "items list is empty"
        $ok = $false
    }
    foreach ($item in $cfg.items) {
        if ([string]::IsNullOrWhiteSpace($item.path)) {
            Write-ERR "item '$($item.alias)' has no path"
            $ok = $false
        }
        elseif (-not (Test-Path -LiteralPath $item.path)) {
            Write-WRN "Path does not exist (will still add): $($item.path)"
        }
    }
    return $ok
}

# ---------------------------------------------------------------
# Return all three registry root paths
# ---------------------------------------------------------------
function Get-RegRoots {
    param([string]$key)
    return @(
        "Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\$key",
        "Registry::HKEY_CLASSES_ROOT\Directory\shell\$key",
        "Registry::HKEY_CLASSES_ROOT\*\shell\$key"
    )
}

# ---------------------------------------------------------------
# INSTALL
# ---------------------------------------------------------------
function Install-Menu {
    $cfg = Get-Cfg
    if (-not (Test-Cfg $cfg)) {
        Write-ERR "Config invalid, aborting."
        exit 1
    }

    $name    = $cfg.menuName
    $safeKey = $name -replace '[\\/:*?"<>|\s]', '_'
    $icon    = if ([string]::IsNullOrWhiteSpace($cfg.menuIcon)) { "shell32.dll,3" } else { $cfg.menuIcon }

    Write-Col "`nInstalling context menu: $name" "Cyan"
    Write-Col "----------------------------------------------" "DarkGray"

    foreach ($root in (Get-RegRoots $safeKey)) {
        try {
            # --- Root entry ---
            if (-not (Test-Path -LiteralPath $root)) {
                New-Item -Path $root -Force | Out-Null
            }

            # MUIVerb  = the visible label of the parent menu item
            # Icon     = the icon shown next to the parent label
            # SubCommands = "" tells Windows to look in \shell subkey
            #               for child items and render them as a flyout
            Set-ItemProperty -LiteralPath $root -Name "MUIVerb"     -Value $name
            Set-ItemProperty -LiteralPath $root -Name "Icon"        -Value $icon
            Set-ItemProperty -LiteralPath $root -Name "SubCommands" -Value ""

            # Remove (Default) value on parent — it would conflict with SubCommands
            $props = Get-Item -LiteralPath $root | Select-Object -ExpandProperty Property
            if ($props -contains "(Default)") {
                Remove-ItemProperty -LiteralPath $root -Name "(Default)" -ErrorAction SilentlyContinue
            }

            # --- Container \shell for sub-items ---
            $shellKey = "$root\shell"
            if (-not (Test-Path -LiteralPath $shellKey)) {
                New-Item -Path $shellKey -Force | Out-Null
            }

            # --- One sub-entry per item ---
            $idx = 1
            foreach ($item in $cfg.items) {
                $label = if ([string]::IsNullOrWhiteSpace($item.alias)) { $item.path } else { $item.alias }

                $subKey = "$shellKey\item$idx"
                $cmdKey = "$subKey\command"

                if (-not (Test-Path -LiteralPath $subKey)) {
                    New-Item -Path $subKey -Force | Out-Null
                }
                Set-ItemProperty -LiteralPath $subKey -Name "MUIVerb"   -Value $label
                Set-ItemProperty -LiteralPath $subKey -Name "(Default)" -Value $label
                Set-ItemProperty -LiteralPath $subKey -Name "Icon"      -Value "shell32.dll,3"

                if (-not (Test-Path -LiteralPath $cmdKey)) {
                    New-Item -Path $cmdKey -Force | Out-Null
                }
                $cmd = 'explorer.exe "' + $item.path + '"'
                Set-ItemProperty -LiteralPath $cmdKey -Name "(Default)" -Value $cmd

                Write-OK "$label  -->  $($item.path)"
                $idx++
            }

            Write-INF "Registered: $root"
        }
        catch {
            Write-ERR "Registry error at ${root}: $_"
        }
    }

    Write-Col "`nInstall complete!" "Green"
    Write-Col "Right-click on desktop, inside a folder, on a folder, or on a file to see the menu." "Green"
    Write-WRN "If the menu does not appear, restart Explorer:"
    Write-WRN "  taskkill /f /im explorer.exe  &&  Start-Process explorer"
}

# ---------------------------------------------------------------
# UNINSTALL
# ---------------------------------------------------------------
function Uninstall-Menu {
    $cfg     = Get-Cfg
    $safeKey = $cfg.menuName -replace '[\\/:*?"<>|\s]', '_'

    Write-Col "`nUninstalling context menu: $($cfg.menuName)" "Yellow"
    Write-Col "----------------------------------------------" "DarkGray"

    foreach ($root in (Get-RegRoots $safeKey)) {
        if (Test-Path -LiteralPath $root) {
            try {
                Remove-Item -LiteralPath $root -Recurse -Force
                Write-OK "Removed: $root"
            }
            catch {
                Write-ERR "Failed to remove $root : $_"
            }
        }
        else {
            Write-INF "Not found, skipping: $root"
        }
    }

    Write-Col "`nUninstall complete." "Green"
}

# ---------------------------------------------------------------
# UPDATE  (uninstall + install)
# ---------------------------------------------------------------
function Update-Menu {
    Write-Col "`nUpdating context menu..." "Cyan"
    Uninstall-Menu
    Start-Sleep -Milliseconds 500
    Install-Menu
}

# ---------------------------------------------------------------
# STATUS
# ---------------------------------------------------------------
function Show-Status {
    $cfg     = Get-Cfg
    $safeKey = $cfg.menuName -replace '[\\/:*?"<>|\s]', '_'
    $any     = $false

    Write-Col "`n=== Registry Status ===" "Cyan"
    foreach ($root in (Get-RegRoots $safeKey)) {
        if (Test-Path -LiteralPath $root) {
            Write-OK "Installed : $root"

            $shellKey = "$root\shell"
            if (Test-Path -LiteralPath $shellKey) {
                $subItems = Get-ChildItem -LiteralPath $shellKey -ErrorAction SilentlyContinue
                foreach ($sub in $subItems) {
                    $label = (Get-ItemProperty -LiteralPath $sub.PSPath -Name "MUIVerb" -ErrorAction SilentlyContinue).MUIVerb
                    $cmdPath = "$($sub.PSPath)\command"
                    $cmd = if (Test-Path -LiteralPath $cmdPath) {
                        (Get-ItemProperty -LiteralPath $cmdPath -Name "(Default)" -ErrorAction SilentlyContinue)."(Default)"
                    } else { "(no command)" }
                    Write-Col "    - $label  =>  $cmd" "DarkGray"
                }
            }
            $any = $true
        }
        else {
            Write-WRN "Missing   : $root"
        }
    }

    Write-Col "`n=== config.json ===" "Cyan"
    Write-Col "  Menu name  : $($cfg.menuName)" "White"
    Write-Col "  Item count : $($cfg.items.Count)" "White"
    Write-Col "" "White"

    $i = 1
    foreach ($item in $cfg.items) {
        $label  = if ([string]::IsNullOrWhiteSpace($item.alias)) { $item.path } else { $item.alias }
        $exists = Test-Path -LiteralPath $item.path
        $mark   = if ($exists) { "[PATH OK]" } else { "[PATH MISSING]" }
        $clr    = if ($exists) { "Green" } else { "Red" }
        Write-Host "  $i. $label " -ForegroundColor White -NoNewline
        Write-Host $mark -ForegroundColor $clr
        Write-Host "     -> $($item.path)" -ForegroundColor DarkGray
        $i++
    }

    Write-Col "" "White"
    if ($any) {
        Write-Col "Overall state: INSTALLED" "Green"
    }
    else {
        Write-Col "Overall state: NOT INSTALLED" "Red"
        Write-Col "Run:  .\manage.ps1 install" "Yellow"
    }
}

# ---------------------------------------------------------------
# HELP aaaaaaa
# ---------------------------------------------------------------
function Show-Help {
    Write-Col "" "White"
    Write-Col "  Windows Context Menu Manager" "Cyan"
    Write-Col "  ==============================" "DarkGray"
    Write-Col "  Usage:  .\manage.ps1 <action>" "White"
    Write-Col "" "White"
    Write-Col "  Actions:" "White"
    Write-Col "    install    Add/register the context menu (reads config.json)" "White"
    Write-Col "    uninstall  Remove the context menu from the registry" "White"
    Write-Col "    update     Uninstall then re-install (apply config changes)" "White"
    Write-Col "    status     Show installation state and current config" "White"
    Write-Col "    help       Show this help message" "White"
    Write-Col "" "White"
    Write-Col "  Context menu appears when right-clicking:" "White"
    Write-Col "    - Desktop or folder background" "White"
    Write-Col "    - A folder icon" "White"
    Write-Col "    - Any file" "White"
    Write-Col "" "White"
    Write-Col "  NOTE: Must be run as Administrator." "Yellow"
    Write-Col "" "White"
}

# ---------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------
if (-not (Test-Admin)) {
    Write-Col "" "White"
    Write-ERR "Please run this script as Administrator!"
    Write-Col "  Right-click PowerShell -> Run as administrator" "Yellow"
    exit 1
}

switch ($Action) {
    "install"   { Install-Menu   }
    "uninstall" { Uninstall-Menu }
    "update"    { Update-Menu    }
    "status"    { Show-Status    }
    default     { Show-Help      }
}