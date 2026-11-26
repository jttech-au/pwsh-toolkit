function Disable-StaleADObject {
    <#
    .SYNOPSIS
        Disables AD user/computer accounts, stamps the description, and optionally moves them.
    .DESCRIPTION
        Designed to take pipeline input from Get-StaleADComputer / Get-StaleADUser.
        Each account is: disabled -> description prefixed with a dated tag -> moved to
        -TargetPath (if given). Supports -WhatIf / -Confirm. Deletion is deliberately left
        to a separate, later step after a quarantine period.
    .PARAMETER DistinguishedName
        Account DN. Accepts pipeline input by property name.
    .PARAMETER TargetPath
        DN of the quarantine OU to move disabled accounts into.
    .PARAMETER Tag
        Text prefixed to the account description. Default: "Disabled yyyy-MM-dd (stale)".
    .EXAMPLE
        Get-StaleADComputer -DaysInactive 180 | Disable-StaleADObject -TargetPath 'OU=Disabled,DC=contoso,DC=com' -WhatIf
    .EXAMPLE
        Get-StaleADUser | Disable-StaleADObject -Confirm:$false
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [string]$DistinguishedName,

        [string]$TargetPath,

        [string]$Tag = "Disabled $(Get-Date -Format 'yyyy-MM-dd') (stale)",

        [string]$Server
    )

    begin {
        Assert-ModuleAvailable -Name ActiveDirectory
        $common = @{}
        if ($Server) { $common.Server = $Server }
    }

    process {
        if (-not $PSCmdlet.ShouldProcess($DistinguishedName, 'Disable account, tag description, move')) { return }

        try {
            $obj = Get-ADObject -Identity $DistinguishedName -Properties Description @common -ErrorAction Stop
            Disable-ADAccount -Identity $DistinguishedName @common -ErrorAction Stop

            $desc = if ($obj.Description) { "$Tag | $($obj.Description)" } else { $Tag }
            Set-ADObject -Identity $DistinguishedName -Replace @{ description = $desc } @common -ErrorAction Stop

            $newDn = $DistinguishedName
            if ($TargetPath) {
                $moved = Move-ADObject -Identity $DistinguishedName -TargetPath $TargetPath -PassThru @common -ErrorAction Stop
                $newDn = $moved.DistinguishedName
            }

            [pscustomobject]@{
                DistinguishedName = $newDn
                Action            = if ($TargetPath) { 'Disabled+Moved' } else { 'Disabled' }
                Succeeded         = $true
                Error             = $null
            }
        }
        catch {
            Write-Error -Message "Failed on '$DistinguishedName': $($_.Exception.Message)"
            [pscustomobject]@{
                DistinguishedName = $DistinguishedName
                Action            = 'None'
                Succeeded         = $false
                Error             = $_.Exception.Message
            }
        }
    }
}
