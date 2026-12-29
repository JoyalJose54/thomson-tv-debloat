<#
.SYNOPSIS
    Turns the apps that debloat.ps1 disabled back on.
.DESCRIPTION
    Re-enables every app in packages.json and the stock home screen.
    It does not uninstall the replacement launcher.
.EXAMPLE
    .\restore.ps1 -Ip 192.168.1.50 -DryRun
.EXAMPLE
    .\restore.ps1 -Ip 192.168.1.50 -Only com.netflix.mediaclient
#>
param(
    [Parameter(Mandatory)][ValidatePattern('^\d{1,3}(\.\d{1,3}){3}$')][string]$Ip,
    [ValidateRange(1, 65535)][int]$Port = 5555,
    [string]$Only,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

$config = Get-Config
$old = $config.stockLauncher
$apps = @($old) + @($config.packages)
if ($Only) {
    $apps = @($apps | Where-Object { $_.id -eq $Only })
    if (-not $apps) { throw "$Only is not in packages.json." }
}

Connect-Tv -Ip $Ip -Port $Port
if ($DryRun) { Write-Host 'DRY RUN: nothing will be changed.' -ForegroundColor Yellow }

foreach ($app in $apps) {
    if (-not (Test-Disabled $app.id)) { Write-Host "$($app.name): not disabled, skipping."; continue }
    if ($DryRun) { Write-Host "$($app.name): would be enabled."; continue }

    if (-not (Enable-TvPackage $app.id)) { Write-Warning "Could not enable $($app.id)."; continue }
    Write-Host "$($app.name): enabled." -ForegroundColor Green

    if ($app.id -eq $old.id) {
        Invoke-Tv "cmd package set-home-activity $($old.activity)" | Out-Null
        if (Test-HomeButton $old.id) { Write-Host '  Home opens the stock launcher again.' }
        else { Write-Warning 'Press Home on the remote and pick the home screen you want.' }
    }
}
