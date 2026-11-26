function Get-StaleADUser {
    <#
    .SYNOPSIS
        Finds AD user accounts with no logon and no password change within a threshold.
    .DESCRIPTION
        A user is stale when lastLogonTimestamp is older than -DaysInactive (or never set)
        AND pwdLastSet is older than -DaysInactive. Accounts created within the window are
        excluded so new starters who have not logged on yet are not flagged.
        Read-only. Pipe to Disable-StaleADObject to act on the results.
    .PARAMETER DaysInactive
        Age threshold in days. Default 90.
    .PARAMETER SearchBase
        OU distinguished name to search. Defaults to the whole domain.
    .PARAMETER IncludeDisabled
        Include accounts that are already disabled.
    .EXAMPLE
        Get-StaleADUser -DaysInactive 365 -SearchBase 'OU=Accounts,DC=contoso,DC=com' |
            Export-Csv .\stale-users.csv -NoTypeInformation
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

    $cutoffDate = (Get-Date).AddDays(-$DaysInactive)
    $cutoff     = $cutoffDate.ToFileTimeUtc()
    $created    = $cutoffDate.ToUniversalTime().ToString('yyyyMMddHHmmss.0Z')

    $ldap = "(&(objectCategory=person)(objectClass=user)(pwdLastSet<=$cutoff)(whenCreated<=$created)(|(!lastLogonTimestamp=*)(lastLogonTimestamp<=$cutoff)))"
    if (-not $IncludeDisabled) {
        $ldap = "(&$ldap(!userAccountControl:1.2.840.113556.1.4.803:=2))"
    }

    $params = @{
        LDAPFilter = $ldap
        Properties = 'LastLogonDate', 'PasswordLastSet', 'Description', 'whenCreated'
    }
    if ($SearchBase) { $params.SearchBase = $SearchBase }
    if ($Server)     { $params.Server = $Server }

    Get-ADUser @params | ForEach-Object {
        [pscustomobject]@{
            PSTypeName        = 'JTTech.StaleADObject'
            Name              = $_.SamAccountName
            ObjectClass       = 'user'
            Enabled           = $_.Enabled
            LastLogonDate     = $_.LastLogonDate
            PasswordLastSet   = $_.PasswordLastSet
            OperatingSystem   = $null
            WhenCreated       = $_.whenCreated
            DistinguishedName = $_.DistinguishedName
        }
    }
}
