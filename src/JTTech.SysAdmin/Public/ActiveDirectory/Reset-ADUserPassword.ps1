function Reset-ADUserPassword {
    <#
    .SYNOPSIS
        Resets one or many AD user passwords to a supplied SecureString.
    .DESCRIPTION
        The password is never hardcoded, logged or echoed. Prompted for if not supplied.
        Accepts identities from the pipeline (strings or objects with SamAccountName).
    .PARAMETER Identity
        SamAccountName, DN, GUID or SID.
    .PARAMETER NewPassword
        New password as a SecureString. Prompted securely when omitted.
    .PARAMETER ChangePasswordAtLogon
        Force the user to change the password at next sign-in.
    .EXAMPLE
        Get-Content .\users.txt | Reset-ADUserPassword -ChangePasswordAtLogon -WhatIf
    .EXAMPLE
        Import-Csv .\students.csv | Reset-ADUserPassword -NewPassword (Read-Host -AsSecureString 'Password')
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('SamAccountName')]
        [string]$Identity,

        [securestring]$NewPassword,

        [switch]$ChangePasswordAtLogon,

        [string]$Server
    )

    begin {
        Assert-ModuleAvailable -Name ActiveDirectory
        if (-not $NewPassword) {
            $NewPassword = Read-Host -AsSecureString -Prompt 'New password'
        }
        $common = @{}
        if ($Server) { $common.Server = $Server }
    }

    process {
        $id = $Identity.Trim()
        if (-not $id) { return }
        if (-not $PSCmdlet.ShouldProcess($id, 'Reset password')) { return }

        try {
            Set-ADAccountPassword -Identity $id -Reset -NewPassword $NewPassword @common -ErrorAction Stop
            if ($ChangePasswordAtLogon) {
                Set-ADUser -Identity $id -ChangePasswordAtLogon $true @common -ErrorAction Stop
            }
            [pscustomobject]@{ Identity = $id; Succeeded = $true; Error = $null }
        }
        catch {
            Write-Warning "${id}: $($_.Exception.Message)"
            [pscustomobject]@{ Identity = $id; Succeeded = $false; Error = $_.Exception.Message }
        }
    }
}
