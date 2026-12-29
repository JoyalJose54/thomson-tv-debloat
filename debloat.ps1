<#
.SYNOPSIS
    Disables bloatware on a Thomson CV960XH_A50 Android TV over ADB.
.DESCRIPTION
    Asks before every change. Apps are disabled, not deleted. Undo with restore.ps1.
.EXAMPLE
    .\debloat.ps1 -Ip 192.168.1.50 -DryRun
.EXAMPLE
    .\debloat.ps1 -Ip 192.168.1.50 -IncludeOptional
#>
param(
    [Parameter(Mandatory)][ValidatePattern('^\d{1,3}(\.\d{1,3}){3}$')][string]$Ip,
    [ValidateRange(1, 65535)][int]$Port = 5555,
    [switch]$IncludeOptional,
    [switch]$DryRun,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

$config = Get-Config
Connect-Tv -Ip $Ip -Port $Port
Assert-TestedRom -TestedRom $config.testedRom -Force:$Force
if ($DryRun) { Write-Host 'DRY RUN: nothing will be changed.' -ForegroundColor Yellow }

# 1. Apps
foreach ($app in $config.packages) {
    if ($app.optional -and -not $IncludeOptional) { continue }

    Write-Host "`n$($app.name) ($($app.id))" -ForegroundColor Cyan
    if (-not (Test-Installed $app.id)) { Write-Host '  Not installed, skipping.'; continue }
    if (Test-Disabled $app.id) { Write-Host '  Already disabled.'; continue }

    Write-Host "  $($app.about)"
    Write-Host "  You lose: $($app.youLose)"
    if ($DryRun) { Write-Host '  Would ask to disable this.'; continue }
    if (-not (Confirm-Step '  Disable it?')) { Write-Host '  Kept.'; continue }

    if (Disable-TvPackage $app.id) { Write-Host '  Disabled.' -ForegroundColor Green }
    else { Write-Warning "Could not disable $($app.id)." }
}

# 2. Home screen. Only done when the replacement is installed and proven to work.
$new = $config.newLauncher
$old = $config.stockLauncher
Write-Host "`n$($old.name) ($($old.id))" -ForegroundColor Cyan

if (-not (Test-Installed $old.id)) { Write-Host '  Not installed, skipping.'; return }
if (Test-Disabled $old.id) { Write-Host '  Already disabled.'; return }
if (-not (Test-Installed $new.id) -or (Test-Disabled $new.id)) {
    Write-Host "  Kept, because $($new.name) is not installed and enabled. Get it from:"
    Write-Host "  $($new.url)"
    return
}
if ($DryRun) { Write-Host "  Would ask to replace this with $($new.name)."; return }

Write-Host "  Open $($new.name) on the TV first and check your remote, HDMI and Settings."
if (-not (Confirm-Step "  Replace the home screen with $($new.name)?")) { Write-Host '  Kept.'; return }

Invoke-Tv "cmd package set-home-activity $($new.activity)" | Out-Null
$worked = $false
try {
    # Check the new launcher while the old one is still available.
    if (Test-HomeButton $new.id) {
        $worked = (Disable-TvPackage $old.id) -and (Test-HomeButton $new.id)
    }
}
finally {
    if (-not $worked) {
        Write-Warning "$($new.name) did not take over. Putting the old home screen back."
        $restored = Enable-TvPackage $old.id
        Invoke-Tv "cmd package set-home-activity $($old.activity)" | Out-Null
        if (-not $restored) { Write-Warning "Run this by hand: adb -s $script:Tv shell pm enable $($old.id)" }
    }
}
if ($worked) {
    Write-Host "  Done. Home now opens $($new.name)." -ForegroundColor Green
    Write-Host '  Restart the TV and check that everything still works.'
}
