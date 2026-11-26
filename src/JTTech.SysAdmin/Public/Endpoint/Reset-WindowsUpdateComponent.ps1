function Reset-WindowsUpdateComponent {
    <#
    .SYNOPSIS
        Resets the Windows Update client: stops services, renames caches, restarts, rescans.
    .DESCRIPTION
        Current-generation equivalent of the old "WU fix" scripts for Windows 10/11 and
        Server 2016+:
          - stops wuauserv, bits, cryptsvc, usosvc
          - renames SoftwareDistribution and catroot2 (timestamped, previous backups removed)
          - clears BITS queue files (qmgr*.dat)
          - optional: clears the WSUS client identity (-ResetWsusClientId) for cloned images
          - optional: removes local WU policy (-RemoveUpdatePolicy). Intune/GPO will reapply.
          - restarts services and triggers a scan with UsoClient
        Deliberately does NOT re-register legacy DLLs (regsvr32 atl.dll, msxml.dll...) - that
        advice dates from Windows 7 and is unnecessary on supported Windows.
    .PARAMETER ResetWsusClientId
        Remove SusClientId/SusClientIDValidation/PingID/AccountDomainSid (duplicate-ID fix).
    .PARAMETER RemoveUpdatePolicy
        Delete HKLM:\Software\Policies\Microsoft\Windows\WindowsUpdate.
    .EXAMPLE
        Reset-WindowsUpdateComponent -WhatIf
    .EXAMPLE
        Reset-WindowsUpdateComponent -ResetWsusClientId -Confirm:$false
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [switch]$ResetWsusClientId,

        [switch]$RemoveUpdatePolicy
    )

    $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Run elevated (Administrator).'
    }

    if (-not $PSCmdlet.ShouldProcess($env:COMPUTERNAME, 'Reset Windows Update components')) { return }

    $services = 'wuauserv', 'bits', 'cryptsvc', 'usosvc'
    $stamp = Get-Date -Format 'yyyyMMddHHmmss'

    Write-Verbose 'Stopping services'
    foreach ($svc in $services) {
        Get-Service -Name $svc -ErrorAction SilentlyContinue | Where-Object Status -ne 'Stopped' |
            Stop-Service -Force -ErrorAction Stop
    }

    foreach ($dir in "$env:SystemRoot\SoftwareDistribution", "$env:SystemRoot\System32\catroot2") {
        Get-ChildItem -Path "$dir.bak-*" -Directory -ErrorAction SilentlyContinue |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $dir) {
            Rename-Item -LiteralPath $dir -NewName "$(Split-Path $dir -Leaf).bak-$stamp" -ErrorAction Stop
            Write-Verbose "Renamed $dir"
        }
    }

    Remove-Item -Path "$env:ALLUSERSPROFILE\Microsoft\Network\Downloader\qmgr*.dat" -Force -ErrorAction SilentlyContinue

    if ($ResetWsusClientId) {
        $wuKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate'
        'SusClientId', 'SusClientIDValidation', 'PingID', 'AccountDomainSid' | ForEach-Object {
            Remove-ItemProperty -Path $wuKey -Name $_ -ErrorAction SilentlyContinue
        }
        Write-Verbose 'WSUS client identity cleared'
    }

    if ($RemoveUpdatePolicy) {
        Remove-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -Recurse -Force -ErrorAction SilentlyContinue
        Write-Warning 'Local WU policy removed. Intune/GPO will reapply at next sync.'
    }

    Write-Verbose 'Starting services'
    foreach ($svc in 'cryptsvc', 'bits', 'wuauserv', 'usosvc') {
        Start-Service -Name $svc -ErrorAction SilentlyContinue
    }

    $uso = Join-Path $env:SystemRoot 'System32\UsoClient.exe'
    if (Test-Path $uso) { & $uso StartScan }

    [pscustomobject]@{
        ComputerName      = $env:COMPUTERNAME
        BackupSuffix      = ".bak-$stamp"
        WsusIdReset       = [bool]$ResetWsusClientId
        PolicyRemoved     = [bool]$RemoveUpdatePolicy
        ScanTriggered     = (Test-Path $uso)
    }
}
