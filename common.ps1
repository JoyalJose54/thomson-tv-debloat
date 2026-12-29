# Shared helpers for debloat.ps1 and restore.ps1. Do not run this file directly.

function Invoke-Tv {
    param([string]$Command)
    & adb -s $script:Tv shell $Command | ForEach-Object { "$_".Trim() } | Where-Object { $_ }
}

function Connect-Tv {
    param([string]$Ip, [int]$Port)

    if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
        throw 'adb was not found. Install Android Platform Tools and make sure adb is in your PATH.'
    }
    $script:Tv = "${Ip}:$Port"
    & adb connect $script:Tv | Out-Null

    $line = & adb devices | Where-Object { "$_" -match "^$([regex]::Escape($script:Tv))\s" } | Select-Object -First 1
    if ("$line" -match 'unauthorized') {
        throw 'The TV has not approved this PC. Accept the debugging prompt on the TV, then run this again.'
    }
    if ("$line" -notmatch '\sdevice\s*$') {
        throw "Could not connect to $script:Tv. Check the IP address and that ADB is on."
    }
}

function Get-Config {
    $config = Get-Content (Join-Path $PSScriptRoot 'packages.json') -Raw | ConvertFrom-Json
    $ids = @($config.packages.id) + $config.newLauncher.id + $config.stockLauncher.id
    foreach ($id in $ids) {
        if ($id -notmatch '^[A-Za-z0-9_]+(\.[A-Za-z0-9_]+)+$') { throw "Invalid package name in packages.json: $id" }
    }
    $config
}

function Assert-TestedRom {
    param([string]$TestedRom, [switch]$Force)
    $rom = "$(Invoke-Tv 'getprop ro.build.display.id')"
    Write-Host "TV ROM: $rom"
    if ($rom.StartsWith($TestedRom)) { return }
    if (-not $Force) {
        throw "This was only tested on $TestedRom ROMs. Use -Force to continue at your own risk."
    }
    Write-Warning "Untested ROM. Continuing because -Force was used."
}

function Test-Installed {
    param([string]$Id)
    @(Invoke-Tv 'pm list packages') -contains "package:$Id"
}

function Test-Disabled {
    param([string]$Id)
    @(Invoke-Tv 'pm list packages -d') -contains "package:$Id"
}

function Disable-TvPackage {
    param([string]$Id)
    Invoke-Tv "pm disable-user --user 0 $Id" | Out-Null
    Test-Disabled $Id
}

function Enable-TvPackage {
    param([string]$Id)
    Invoke-Tv "pm enable $Id" | Out-Null
    -not (Test-Disabled $Id)
}

function Test-HomeButton {
    # Presses Home and waits for the given app to come to the front.
    param([string]$Id)
    Invoke-Tv 'input keyevent KEYCODE_HOME' | Out-Null
    for ($i = 0; $i -lt 10; $i++) {
        Start-Sleep -Seconds 1
        $focus = "$(Invoke-Tv 'dumpsys window windows | grep mCurrentFocus')"
        if ($focus.Contains(" $Id/")) { return $true }
    }
    $false
}

function Confirm-Step {
    param([string]$Question)
    (Read-Host "$Question [y/N]") -match '^(y|yes)$'
}
