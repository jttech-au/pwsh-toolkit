function Set-ADUserMailFromSamAccountName {
    <#
    .SYNOPSIS
        Sets the mail attribute to <samAccountName>@<MailDomain> for users in an OU.
    .DESCRIPTION
        Skips users that already have a mail value unless -Force is used. In a hybrid
        environment, only run this where AD is the source of authority for mail.
    .PARAMETER SearchBase
        OU distinguished name containing the users.
    .PARAMETER MailDomain
        Domain part of the address, e.g. contoso.com.
    .PARAMETER Force
        Overwrite existing mail values.
    .EXAMPLE
        Set-ADUserMailFromSamAccountName -SearchBase 'OU=Staff,DC=contoso,DC=com' -MailDomain contoso.com -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string]$SearchBase,

        [Parameter(Mandatory)]
        [ValidatePattern('^[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')]
        [string]$MailDomain,

        [switch]$Force,

        [string]$Server
    )

    Assert-ModuleAvailable -Name ActiveDirectory
    $common = @{}
    if ($Server) { $common.Server = $Server }

    Get-ADUser -Filter * -SearchBase $SearchBase -Properties mail @common | ForEach-Object {
        $address = '{0}@{1}' -f $_.SamAccountName.ToLowerInvariant(), $MailDomain
        if ($_.mail -and -not $Force)       { return }
        if ($_.mail -eq $address)           { return }

        if ($PSCmdlet.ShouldProcess($_.SamAccountName, "Set mail to $address")) {
            Set-ADUser -Identity $_ -EmailAddress $address @common
            [pscustomobject]@{ SamAccountName = $_.SamAccountName; OldMail = $_.mail; NewMail = $address }
        }
    }
}
