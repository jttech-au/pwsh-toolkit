function Move-FsmoRole {
    <#
    .SYNOPSIS
        Transfers FSMO roles to a domain controller (graceful transfer, not seize).
    .PARAMETER Identity
        Target domain controller name.
    .PARAMETER Role
        Roles to move. Default: all five.
    .EXAMPLE
        Move-FsmoRole -Identity DC02 -WhatIf
    .EXAMPLE
        Move-FsmoRole -Identity DC02 -Role PDCEmulator, RIDMaster
    .NOTES
        Check current holders first:
          Get-ADDomain | Select-Object PDCEmulator, RIDMaster, InfrastructureMaster
          Get-ADForest | Select-Object SchemaMaster, DomainNamingMaster
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [string]$Identity,

        [ValidateSet('PDCEmulator', 'RIDMaster', 'InfrastructureMaster', 'DomainNamingMaster', 'SchemaMaster')]
        [string[]]$Role = @('PDCEmulator', 'RIDMaster', 'InfrastructureMaster', 'DomainNamingMaster', 'SchemaMaster')
    )

    Assert-ModuleAvailable -Name ActiveDirectory

    if ($PSCmdlet.ShouldProcess($Identity, "Transfer FSMO roles: $($Role -join ', ')")) {
        Move-ADDirectoryServerOperationMasterRole -Identity $Identity -OperationMasterRole $Role -Confirm:$false -ErrorAction Stop
        Get-ADDomainController -Identity $Identity | Select-Object Name, OperationMasterRoles
    }
}
