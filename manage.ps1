# Windows Context Menu Manager
# Actions: install / uninstall / update / status / help
# Must run as Administrator

param(
    [Parameter(Position=0)]
    [ValidateSet("install","uninstall","update","status","help")]
    [string]$Action = "help"
)

function Write-Col([string]$t,[string]$c="White"){Write-Host $t -ForegroundColor $c}
function Write-OK ([string]$t){Write-Col "  [OK] $t" "Green"}
function Write-ERR([string]$t){Write-Col "  [!!] $t" "Red"}
function Write-INF([string]$t){Write-Col "  [i]  $t" "Cyan"}
function Write-WRN([string]$t){Write-Col "  [?]  $t" "Yellow"}

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p  = New-Object Security.Principal.WindowsPrincipal($id)
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-Cfg {
    $f = Join-Path $PSScriptRoot "config.json"
    if (-not (Test-Path $f)) {
        Write-ERR "config.json not found: $f"
        exit 1
    }
    try {
        return Get-Content $f -Encoding UTF8 | ConvertFrom-Json
    } catch {
        Write-ERR "config.json parse error: $_"
        exit 1
    }
}

function Test-Cfg($cfg) {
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
        } elseif (-not (Test-Path $item.path)) {
            Write-WRN "Path does not exist (will still add): $($item.path)"
        }
    }
    return $ok
}

function Get-RegRoots([string]$key) {
    return @(
        "Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\$key",
        "Registry::HKEY_CLASSES_ROOT\Directory\shell\$key"
    )
}

function Install-Menu {
    $cfg  = Get-Cfg
    if (-not (Test-Cfg $cfg)) { Write-ERR "Config invalid."; exit 1 }

    $name    = $cfg.menuName
    $safeKey = $name -replace '[\\/:*?"<>|]','_'
    $icon    = if ([string]::IsNullOrWhiteSpace($cfg.menuIcon)) { "shell32.dll,3" } else { $cfg.menuIcon }

    Write-Col "`nInstalling: $name" "Cyan"

    foreach ($root in (Get-RegRoots $safeKey)) {
        try {
            if (-not (Test-Path $root)) { New-Item -Path $root -Force | Out-Null }
            Set-ItemProperty -Path $root -Name "(Default)"   -Value $name
            Set-ItemProperty -Path $root -Name "MUIVerb"     -Value $name
            Set-ItemProperty -Path $root -Name "SubCommands" -Value ""
            Set-ItemProperty -Path $root -Name "Icon"        -Value $icon

            $shellKey = "$root\shell"
            if (-not (Test-Path $shellKey)) { New-Item -Path $shellKey -Force | Out-Null }

            $idx = 1
            foreach ($item in $cfg.items) {
                $label  = if ([string]::IsNullOrWhiteSpace($item.alias)) { $item.path } else { $item.alias }
                $subKey = "$shellKey\${idx}_${label}"
                $cmdKey = "$subKey\command"

                if (-not (Test-Path $subKey)) { New-Item -Path $subKey -Force | Out-Null }
                Set-ItemProperty -Path $subKey -Name "(Default)" -Value $label
                Set-ItemProperty -Path $subKey -Name "Icon"      -Value "shell32.dll,3"

                if (-not (Test-Path $cmdKey)) { New-Item -Path $cmdKey -Force | Out-Null }
                Set-ItemProperty -Path $cmdKey -Name "(Default)" -Value "explorer.exe `"$($item.path)`""

                Write-OK "  $label  -->  $($item.path)"
                $idx++
            }
        } catch {
            Write-ERR "Registry error at $root : $_"
        }
    }
    Write-Col "`nDone! Right-click desktop or folder to see the menu." "Green"
    Write-WRN "If menu missing, restart Explorer: taskkill /f /im explorer.exe && explorer"
}

function Uninstall-Menu {
    $cfg     = Get-Cfg
    $safeKey = $cfg.menuName -replace '[\\/:*?"<>|]','_'

    Write-Col "`nUninstalling: $($cfg.menuName)" "Yellow"

    foreach ($root in (Get-RegRoots $safeKey)) {
        if (Test-Path $root) {
            try {
                Remove-Item -Path $root -Recurse -Force
                Write-OK "Removed: $root"
            } catch {
                Write-ERR "Failed: $root --> $_"
            }
        } else {
            Write-INF "Not found, skip: $root"
        }
    }
    Write-Col "`nUninstall complete." "Green"
}

function Update-Menu {
    Write-Col "`nUpdating menu..." "Cyan"
    Uninstall-Menu
    Start-Sleep -Milliseconds 300
    Install-Menu
}

function Show-Status {
    $cfg     = Get-Cfg
    $safeKey = $cfg.menuName -replace '[\\/:*?"<>|]','_'
    $any     = $false

    Write-Col "`n=== Status ===" "Cyan"
    foreach ($root in (Get-RegRoots $safeKey)) {
        if (Test-Path $root) { Write-OK "Installed : $root"; $any = $true }
        else                  { Write-WRN "Missing   : $root" }
    }

    Write-Col "`n=== Config ===" "Cyan"
    Write-Col "  Menu name : $($cfg.menuName)" "White"
    Write-Col "  Item count: $($cfg.items.Count)" "White"
    Write-Col "" "White"

    $i = 1
    foreach ($item in $cfg.items) {
        $label  = if ([string]::IsNullOrWhiteSpace($item.alias)) { $item.path } else { $item.alias }
        $exists = Test-Path $item.path
        $mark   = if ($exists) { "[OK]" } else { "[--]" }
        $clr    = if ($exists) { "Green" } else { "Red" }
        Write-Host "  $i. $label " -ForegroundColor White -NoNewline
        Write-Host $mark -ForegroundColor $clr
        Write-Host "     -> $($item.path)" -ForegroundColor DarkGray
        $i++
    }

    if ($any) { Write-Col "`nState: INSTALLED" "Green" }
    else       { Write-Col "`nState: NOT INSTALLED  (run: .\manage.ps1 install)" "Red" }
}

function Show-Help {
    Write-Col @"

  Windows Context Menu Manager
  ==============================
  Usage:  .\manage.ps1 <action>

  Actions:
    install    - Add menu from config.json
    uninstall  - Remove menu
    update     - Uninstall then re-install
    status     - Show install state and config
    help       - Show this help

  Edit config.json, then run 'update' to apply changes.
  NOTE: Must run as Administrator.
"@ "White"
}

# ---- entry point ----
if (-not (Test-Admin)) {
    Write-Col "`n[ERROR] Please run as Administrator!" "Red"
    exit 1
}

switch ($Action) {
    "install"   { Install-Menu }
    "uninstall" { Uninstall-Menu }
    "update"    { Update-Menu }
    "status"    { Show-Status }
    default     { Show-Help }
}