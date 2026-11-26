function Get-StaleADComputer {
    <#
    .SYNOPSIS
        Finds AD computer accounts that have not logged on or rotated their password recently.
    .DESCRIPTION
        A computer is stale when BOTH lastLogonTimestamp and pwdLastSet are older than
        -DaysInactive (domain members rotate their machine password every 30 days by default,
        so a recent pwdLastSet means the device is alive even if lastLogonTimestamp lags).
        lastLogonTimestamp replicates lazily (9-14 days), so keep DaysInactive well above 14.
        Read-only. Pipe to Disable-StaleADObject to act on the results.
    .PARAMETER DaysInactive
        Age threshold in days. Default 90.
    .PARAMETER SearchBase
        OU distinguished name to search. Defaults to the whole domain.
    .PARAMETER IncludeDisabled
        Include accounts that are already disabled.
    .EXAMPLE
        Get-StaleADComputer -DaysInactive 120 | Format-Table Name, LastLogonDate, OperatingSystem
    .EXAMPLE
        Get-StaleADComputer -SearchBase 'OU=Computers,DC=contoso,DC=com' |
            Disable-StaleADObject -TargetPath 'OU=Disabled,DC=contoso,DC=com' -WhatIf
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [ValidateRange(15, 3650)]
        [int]$DaysInactive = 90,

        [string]$SearchBase,

        [switch]$IncludeDisabled,

        [string]$Server
    )

    Assert-ModuleAvailable -Name ActiveDirectory -InstallHint 'Install RSAT: Add-WindowsCapability -Online -Name Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0'

    $cutoff = (Get-Date).AddDays(-$DaysInactive).ToFileTimeUtc()
    $ldap = "(&(objectCategory=computer)(pwdLastSet<=$cutoff)(|(!lastLogonTimestamp=*)(lastLogonTimestamp<=$cutoff)))"
    if (-not $IncludeDisabled) {
        $ldap = "(&$ldap(!userAccountControl:1.2.840.113556.1.4.803:=2))"
    }

    $params = @{
        LDAPFilter = $ldap
        Properties = 'LastLogonDate', 'PasswordLastSet', 'OperatingSystem', 'Description', 'whenCreated'
    }
    if ($SearchBase) { $params.SearchBase = $SearchBase }
    if ($Server)     { $params.Server = $Server }

    Get-ADComputer @params | ForEach-Object {
        [pscustomobject]@{
            PSTypeName        = 'JTTech.StaleADObject'
            Name              = $_.Name
            ObjectClass       = 'computer'
            Enabled           = $_.Enabled
            LastLogonDate     = $_.LastLogonDate
            PasswordLastSet   = $_.PasswordLastSet
            OperatingSystem   = $_.OperatingSystem
            WhenCreated       = $_.whenCreated
            DistinguishedName = $_.DistinguishedName
        }
    }
}
