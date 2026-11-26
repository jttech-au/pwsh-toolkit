function Remove-UnprovisionedAppxPackage {
    <#
    .SYNOPSIS
        Removes per-user Appx packages that are not provisioned for the device (pre-sysprep).
    .DESCRIPTION
        Sysprep fails when an app is installed for a user but not provisioned. Run this as the
        step before sysprep in an image-build task sequence. Logs to the task sequence log
        directory when running inside MDT/ConfigMgr/DeployR, otherwise $env:TEMP.

        Adapted from RemoveUserApps.ps1 by Michael Niehaus (Microsoft).
    .EXAMPLE
        Remove-UnprovisionedAppxPackage -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param()

    $logDir = $env:TEMP
    try {
        $ts = New-Object -ComObject Microsoft.SMS.TSEnvironment -ErrorAction Stop
        $logDir = if ($ts.Value('LogPath')) { $ts.Value('LogPath') } else { $ts.Value('_SMSTSLogPath') }
    }
    catch { Write-Verbose 'Not running in a task sequence; logging to TEMP' }

    $transcript = Join-Path $logDir 'Remove-UnprovisionedAppxPackage.log'
    Start-Transcript -Path $transcript -Append | Out-Null
    try {
        $provisioned = Get-AppxProvisionedPackage -Online
        $removed = 0

        # Two passes: dependencies may only be removable after the parent app is gone.
        foreach ($pass in 1..2) {
            Get-AppxPackage | Where-Object SignatureKind -ne 'System' | ForEach-Object {
                $pkg = $_
                $match = $provisioned | Where-Object { $_.DisplayName -eq $pkg.Name -and $_.Version -eq $pkg.Version }
                if (-not $match -and $PSCmdlet.ShouldProcess("$($pkg.Name) $($pkg.Version)", 'Remove-AppxPackage')) {
                    try {
                        Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction Stop
                        $removed++
                        [pscustomobject]@{ Pass = $pass; Name = $pkg.Name; Version = $pkg.Version; Removed = $true }
                    }
                    catch {
                        Write-Warning "$($pkg.Name): $($_.Exception.Message)"
                    }
                }
            }
        }
        Write-Verbose "Packages removed: $removed"
    }
    finally {
        Stop-Transcript | Out-Null
    }
}
