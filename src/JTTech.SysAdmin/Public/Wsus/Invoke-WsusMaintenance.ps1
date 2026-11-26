function Invoke-WsusMaintenance {
    <#
    .SYNOPSIS
        Runs routine WSUS cleanup and optionally declines updates by title or classification.
    .DESCRIPTION
        Wraps Invoke-WsusServerCleanup (superseded/expired declines, obsolete updates and
        computers, unneeded content, compression) and can decline updates matching title
        patterns or classifications (e.g. Drivers).

        WSUS is deprecated by Microsoft (no new features). Plan the move to Windows Update for
        Business / Windows Autopatch via Intune; keep this for remaining on-prem servers only.
    .PARAMETER DeclineTitle
        Wildcard patterns; matching, not-yet-declined updates are declined.
    .PARAMETER DeclineClassification
        Update classifications to decline entirely, e.g. 'Drivers'.
    .EXAMPLE
        Invoke-WsusMaintenance -WhatIf
    .EXAMPLE
        Invoke-WsusMaintenance -DeclineClassification Drivers -DeclineTitle '*Windows Server 2008*','*ARM64*'
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType([pscustomobject])]
    param(
        [string]$WsusServer = 'localhost',

        [ValidateRange(1, 65535)]
        [int]$Port = 8530,

        [switch]$UseSsl,

        [string[]]$DeclineTitle = @(),

        [string[]]$DeclineClassification = @(),

        [switch]$SkipCleanup
    )

    Assert-ModuleAvailable -Name UpdateServices -InstallHint 'Install-WindowsFeature UpdateServices-API'

    $wsus = Get-WsusServer -Name $WsusServer -PortNumber $Port -UseSsl:$UseSsl -ErrorAction Stop
    $declined = 0

    if ($DeclineTitle -or $DeclineClassification) {
        $updates = $wsus.GetUpdates() | Where-Object { -not $_.IsDeclined }
        foreach ($u in $updates) {
            $byTitle = $DeclineTitle | Where-Object { $u.Title -like $_ }
            $byClass = $u.UpdateClassificationTitle -in $DeclineClassification
            if (($byTitle -or $byClass) -and $PSCmdlet.ShouldProcess($u.Title, 'Decline update')) {
                $u.Decline()
                $declined++
            }
        }
    }

    $cleanup = $null
    if (-not $SkipCleanup -and $PSCmdlet.ShouldProcess($WsusServer, 'Invoke-WsusServerCleanup (all options)')) {
        $cleanup = $wsus | Invoke-WsusServerCleanup -DeclineSupersededUpdates -DeclineExpiredUpdates `
            -CleanupObsoleteUpdates -CleanupObsoleteComputers -CleanupUnneededContentFiles -CompressUpdates
    }

    [pscustomobject]@{
        WsusServer     = $WsusServer
        DeclinedByRule = $declined
        CleanupResult  = $cleanup
    }
}
