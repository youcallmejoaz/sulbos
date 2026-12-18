<#
.SYNOPSIS
    Lists the apps installed on this Windows PC and saves them to windows-apps.csv on the Desktop.

.DESCRIPTION
    SulbOS Phase 0 helper. Read-only: it only reads the list of installed programs
    (the same list that "Installed apps" in Windows Settings uses) and the list of
    Microsoft Store apps for the current user. It changes nothing, needs no
    administrator rights, and sends nothing anywhere. The only file it writes is
    the CSV on your Desktop (or the path given with -OutFile).

    How to run (one paste in PowerShell, from the folder that holds this file):
        powershell -NoProfile -ExecutionPolicy Bypass -File .\windows-apps.ps1

    The ExecutionPolicy setting above applies only to this one run. It does not
    change any Windows setting.

.PARAMETER OutFile
    Where to save the CSV. Default: windows-apps.csv on your Desktop.

.PARAMETER NoPause
    Do not wait for Enter at the end.
#>
[CmdletBinding()]
param(
    [string]$OutFile = '',
    [switch]$NoPause
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Continue'

function Get-InstallDateText {
    param([object]$Raw)
    if ($null -eq $Raw) { return '' }
    $text = [string]$Raw
    if ($text -match '^\d{8}$') {
        try {
            return ([datetime]::ParseExact($text, 'yyyyMMdd', [Globalization.CultureInfo]::InvariantCulture)).ToString('yyyy-MM-dd')
        } catch {
            return $text
        }
    }
    return $text
}

function Get-AppKind {
    param([string]$Name, [string]$Publisher)
    $runtimePattern = '^(Microsoft Visual C\+\+|Microsoft \.NET|Microsoft Windows Desktop Runtime|Microsoft ASP\.NET|Windows Software Development Kit|Microsoft Update Health Tools|Update for |Security Update for |Microsoft Edge WebView2)'
    $driverPattern = '(Driver|Chipset|Firmware|Realtek|Intel\(R\)|Dell (Update|SupportAssist|Command|Optimizer|Power Manager|Digital Delivery)|Synaptics|ELAN|Qualcomm|Killer)'
    if ($Name -match $runtimePattern) { return 'Runtime or update' }
    if ($Name -match $driverPattern -or $Publisher -match '^(Intel|Realtek|Synaptics|ELAN|Qualcomm)') { return 'Driver or hardware tool' }
    return 'App'
}

function Read-UninstallKey {
    param([string]$Path, [string]$Scope, [string]$Arch)
    $items = @()
    if (-not (Test-Path -LiteralPath $Path)) { return $items }
    foreach ($key in (Get-ChildItem -LiteralPath $Path -ErrorAction SilentlyContinue)) {
        $p = Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
        if ($null -eq $p) { continue }
        $names = $p.PSObject.Properties.Name
        if ($names -notcontains 'DisplayName') { continue }
        $name = [string]$p.DisplayName
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        if ($names -contains 'SystemComponent' -and [string]$p.SystemComponent -eq '1') { continue }
        if ($names -contains 'ParentKeyName' -and -not [string]::IsNullOrWhiteSpace([string]$p.ParentKeyName)) { continue }
        if ($names -contains 'ReleaseType' -and ([string]$p.ReleaseType) -match '^(Update|Hotfix|Security Update|ServicePack)$') { continue }

        $version = ''
        if ($names -contains 'DisplayVersion') { $version = [string]$p.DisplayVersion }
        $publisher = ''
        if ($names -contains 'Publisher') { $publisher = [string]$p.Publisher }
        $installDate = ''
        if ($names -contains 'InstallDate') { $installDate = Get-InstallDateText $p.InstallDate }
        $sizeMb = ''
        if ($names -contains 'EstimatedSize' -and $null -ne $p.EstimatedSize) {
            try { $sizeMb = [math]::Round(([double]$p.EstimatedSize) / 1024, 1) } catch { $sizeMb = '' }
        }

        $items += [pscustomobject]@{
            Name          = $name.Trim()
            Version       = $version.Trim()
            Publisher     = $publisher.Trim()
            Source        = "Desktop app ($Scope)"
            Architecture  = $Arch
            Kind          = (Get-AppKind -Name $name -Publisher $publisher)
            InstallDate   = $installDate
            SizeMB        = $sizeMb
            'SulbOS plan' = ''
        }
    }
    return $items
}

function Get-StorePackageList {
    # Main packages only where supported; plain list on older Windows 10 builds.
    try {
        return @(Get-AppxPackage -PackageTypeFilter Main -ErrorAction Stop)
    } catch {
        return @(Get-AppxPackage -ErrorAction Stop)
    }
}

function Read-StoreApps {
    $items = @()
    $packages = @()
    try {
        $packages = Get-StorePackageList
    } catch {
        if ($PSVersionTable.PSEdition -eq 'Core') {
            try {
                Import-Module Appx -UseWindowsPowerShell -ErrorAction Stop -WarningAction SilentlyContinue
                $packages = Get-StorePackageList
            } catch {
                Write-Host '  Could not read Microsoft Store apps in this PowerShell. Desktop apps are still listed.'
                return $items
            }
        } else {
            Write-Host '  Could not read Microsoft Store apps. Desktop apps are still listed.'
            return $items
        }
    }
    foreach ($pkg in $packages) {
        if ($null -eq $pkg) { continue }
        if ($pkg.IsFramework) { continue }
        $kind = [string]$pkg.SignatureKind
        if ($kind -ne 'Store' -and $kind -ne 'Developer') { continue }

        $display = $pkg.Name
        try {
            $manifest = Get-AppxPackageManifest -Package $pkg -ErrorAction Stop
            $candidate = [string]$manifest.Package.Properties.DisplayName
            if (-not [string]::IsNullOrWhiteSpace($candidate) -and $candidate -notlike 'ms-resource:*') {
                $display = $candidate
            }
        } catch {
            # Keep the package name if the manifest cannot be read.
        }

        $publisher = ''
        if ($pkg.PSObject.Properties.Name -contains 'PublisherDisplayName') { $publisher = [string]$pkg.PublisherDisplayName }
        if ([string]::IsNullOrWhiteSpace($publisher)) { $publisher = [string]$pkg.Publisher }

        $items += [pscustomobject]@{
            Name          = $display.Trim()
            Version       = [string]$pkg.Version
            Publisher     = $publisher.Trim()
            Source        = 'Microsoft Store app'
            Architecture  = [string]$pkg.Architecture
            Kind          = 'App'
            InstallDate   = ''
            SizeMB        = ''
            'SulbOS plan' = ''
        }
    }
    return $items
}

# --- Main -----------------------------------------------------------------

Write-Host ''
Write-Host 'SulbOS: listing the apps installed on this PC (read-only).'
Write-Host ''

if ([string]::IsNullOrWhiteSpace($OutFile)) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    if ([string]::IsNullOrWhiteSpace($desktop)) { $desktop = Join-Path $env:USERPROFILE 'Desktop' }
    $OutFile = Join-Path $desktop 'windows-apps.csv'
}

$all = @()
# @() around each call: a function that finds nothing must add nothing (not a $null entry).
$all += @(Read-UninstallKey -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall' -Scope 'all users' -Arch '64-bit')
$all += @(Read-UninstallKey -Path 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall' -Scope 'all users' -Arch '32-bit')
$all += @(Read-UninstallKey -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall' -Scope 'this user' -Arch '')
$all += @(Read-UninstallKey -Path 'HKCU:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall' -Scope 'this user' -Arch '32-bit')
$desktopCount = @($all).Count
$all += @(Read-StoreApps)
$all = @($all | Where-Object { $null -ne $_ })
$storeCount = @($all).Count - $desktopCount

# Remove exact duplicates (the same app listed twice) and sort by name.
$unique = @($all | Sort-Object -Property @('Name', 'Version', 'Source') -Unique | Sort-Object -Property @('Kind', 'Name'))

try {
    $unique | Export-Csv -LiteralPath $OutFile -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
    Write-Host ("Saved {0} entries to: {1}" -f $unique.Count, $OutFile)
} catch {
    Write-Host ("Could not save the file: {0}" -f $_.Exception.Message)
}

Write-Host ("  Desktop apps: {0}. Microsoft Store apps: {1}." -f $desktopCount, $storeCount)

# Quick look at the apps that matter most for SulbOS planning.
$watch = 'Upwork|Brave|Claude|WhatsApp|Zoom|OBS|Office|Word|Excel|PowerPoint|LibreOffice|Visual Studio Code|Cursor|Git|GitHub|Node|Python|Docker|CapCut|Premiere|DaVinci|Descript|Canva|Figma|Slack|Discord|Telegram|Notion|Spotify|VLC|Macify|Chrome|Firefox|Edge'
$found = $unique | Where-Object { $_.Kind -eq 'App' -and $_.Name -match $watch } | Select-Object -ExpandProperty Name -Unique
if (@($found).Count -gt 0) {
    Write-Host ''
    Write-Host 'Apps that matter most for planning (full list is in the file):'
    foreach ($n in $found) { Write-Host ("  - {0}" -f $n) }
}

Write-Host ''
Write-Host 'Nothing was changed on this PC. The file stays on your PC until you share it.'
Write-Host 'Next: send windows-apps.csv to Claude in your SulbOS chat (do not upload it to the public repo).'

if (-not $NoPause -and $Host.Name -eq 'ConsoleHost') {
    Write-Host ''
    [void](Read-Host 'Press Enter to close this window')
}
