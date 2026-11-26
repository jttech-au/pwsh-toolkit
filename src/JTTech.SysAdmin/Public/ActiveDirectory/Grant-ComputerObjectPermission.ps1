function Grant-ComputerObjectPermission {
    <#
    .SYNOPSIS
        Delegates the minimum rights needed to create/join computer objects in an OU.
    .DESCRIPTION
        Grants a deployment/join account (MDT, DeployR, ConfigMgr, etc.) rights to create
        and delete computer objects, reset/change their passwords and write DNS host name /
        SPN - nothing more. Uses dsacls.exe.

        Adapted from Configure-OUPermissions.ps1 by Mikael Nystrom and Johan Arwidmark
        (deploymentfundamentals.com), provided "AS IS".
    .PARAMETER Identity
        SamAccountName of the account (or gMSA) to delegate to.
    .PARAMETER OrganizationalUnit
        Full distinguished name of the target OU.
    .EXAMPLE
        Grant-ComputerObjectPermission -Identity svc-join -OrganizationalUnit 'OU=Deploy,OU=Computers,DC=contoso,DC=com' -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [ValidatePattern('^[^"/\\\[\]:;|=,+*?<>()]{1,64}$')]   # valid sAMAccountName; blocks LDAP filter injection
        [string]$Identity,

        [Parameter(Mandatory)]
        [ValidatePattern('^OU=.+,DC=.+')]
        [string]$OrganizationalUnit
    )

    Assert-ModuleAvailable -Name ActiveDirectory

    $domain  = Get-ADDomain -ErrorAction Stop
    $account = Get-ADObject -LDAPFilter "(sAMAccountName=$Identity)" -ErrorAction Stop
    if (-not $account) { throw "Account '$Identity' not found." }
    $principal = '{0}\{1}' -f $domain.NetBIOSName, $Identity

    $grants = @(
        @('CCDC;Computer',                                     'T'),
        @('LC;;Computer',                                      'S'),
        @('RC;;Computer',                                      'S'),
        @('WD;;Computer',                                      'S'),
        @('WP;;Computer',                                      'S'),
        @('RP;;Computer',                                      'S'),
        @('CA;Reset Password;Computer',                        'S'),
        @('CA;Change Password;Computer',                       'S'),
        @('WS;Validated write to service principal name;Computer', 'S'),
        @('WS;Validated write to DNS host name;Computer',     'S')
    )

    if (-not $PSCmdlet.ShouldProcess($OrganizationalUnit, "Delegate computer-object rights to $principal")) { return }

    foreach ($g in $grants) {
        $output = & dsacls.exe $OrganizationalUnit /G "${principal}:$($g[0])" "/I:$($g[1])" 2>&1
        if ($LASTEXITCODE -ne 0) { throw "dsacls failed for '$($g[0])': $output" }
    }
    Write-Verbose "Delegation applied to $OrganizationalUnit for $principal"
}
