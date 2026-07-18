<#
.SYNOPSIS
Inspect, disable, or restore a Bluetooth headset's Windows Hands-Free profile.

.DESCRIPTION
Targets only the Bluetooth Hands-Free Audio Gateway (service UUID 0000111E)
whose friendly name matches HeadsetName. Disabling this profile prevents games
and voice applications from switching Bluetooth playback from high-quality
stereo to low-quality bidirectional HFP audio.

.EXAMPLE
.\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Status

.EXAMPLE
.\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Disable -WhatIf

.EXAMPLE
.\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Enable
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$HeadsetName,

    [ValidateSet('Status', 'Disable', 'Enable')]
    [string]$Action = 'Status'
)

$ErrorActionPreference = 'Stop'
$handsFreeAgPrefix = 'BTHENUM\{0000111E-'
$escapedName = [WildcardPattern]::Escape($HeadsetName)
$namePattern = "*$escapedName*"

function Get-MatchingHandsFreeDevices {
    @(Get-PnpDevice | Where-Object {
        $_.FriendlyName -like $namePattern -and
        ($_.InstanceId -like "$handsFreeAgPrefix*" -or
         $_.InstanceId -like 'BTHHFENUM\*' -or
         $_.FriendlyName -like '*Hands-Free*')
    })
}

function Get-HandsFreeAgTarget {
    $targets = @(Get-MatchingHandsFreeDevices | Where-Object {
        $_.InstanceId -like "$handsFreeAgPrefix*"
    })

    if ($targets.Count -ne 1) {
        $summary = if ($targets.Count -eq 0) {
            'No matching Bluetooth Hands-Free AG device was found.'
        }
        else {
            "Found $($targets.Count) matching Bluetooth Hands-Free AG devices. Use a more specific headset name."
        }
        throw "$summary Run with -Action Status and inspect the candidates before changing anything."
    }

    $targets[0]
}

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Write-DeviceState {
    param([object[]]$Devices)

    $Devices |
        Sort-Object FriendlyName, InstanceId |
        Select-Object Status, Class, FriendlyName, InstanceId, Problem, ConfigManagerErrorCode |
        Format-List
}

$matches = Get-MatchingHandsFreeDevices
if ($Action -eq 'Status') {
    if ($matches.Count -eq 0) {
        throw "No hands-free devices matching '$HeadsetName' were found."
    }
    Write-DeviceState -Devices $matches
    return
}

if (-not $WhatIfPreference -and -not (Test-IsAdministrator)) {
    throw 'Disable and Enable actions require an elevated PowerShell session.'
}

$target = Get-HandsFreeAgTarget
$verb = if ($Action -eq 'Disable') { 'disable' } else { 'enable' }
$operation = "$Action Bluetooth Hands-Free Audio Gateway"

Write-Host 'Before:'
Write-DeviceState -Devices @($target)

if ($PSCmdlet.ShouldProcess("$($target.FriendlyName) [$($target.InstanceId)]", $operation)) {
    $pnputilOutput = & "$env:SystemRoot\System32\pnputil.exe" "/$verb-device" $target.InstanceId 2>&1
    $exitCode = $LASTEXITCODE
    $pnputilOutput | ForEach-Object { Write-Host $_ }

    if ($exitCode -notin @(0, 3010)) {
        throw "pnputil failed with exit code $exitCode."
    }

    if ($exitCode -eq 3010) {
        Write-Warning 'The device change succeeded, but Windows requires a restart.'
    }

    Start-Sleep -Milliseconds 500
    Write-Host 'After:'
    Write-DeviceState -Devices @(Get-PnpDevice -InstanceId $target.InstanceId)
}
