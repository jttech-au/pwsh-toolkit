function New-SecureSmbShare {
    <#
    .SYNOPSIS
        Creates a folder + SMB share with NTFS-driven permissions (one function, any share).
    .DESCRIPTION
        Replaces copy-pasted TAKEOWN/icacls blocks. Pattern:
          - Share permission: Authenticated Users = Full (NTFS is the real control)
          - NTFS: inheritance disabled; SYSTEM + Administrators Full; then the groups you pass
            for FullControl / Modify / ReadAndExecute
          - Access-based enumeration on by default; SMB encryption optional
        For home-folder roots use -HomeFolderRoot: users get traverse/create-folder on the
        root only and CREATOR OWNER gets Full on subfolders.
    .PARAMETER Path
        Local folder path (created if missing).
    .PARAMETER Name
        Share name. Append $ to hide it.
    .EXAMPLE
        New-SecureSmbShare -Path 'D:\Shares\Staff' -Name 'Staff$' -Modify 'CONTOSO\grp_staff' -WhatIf
    .EXAMPLE
        New-SecureSmbShare -Path 'D:\Shares\Public' -Name 'Public$' -Modify 'CONTOSO\grp_staff' -ReadAndExecute 'CONTOSO\grp_students'
    .EXAMPLE
        New-SecureSmbShare -Path 'D:\Users\Staff' -Name 'StaffHome$' -HomeFolderRoot 'CONTOSO\grp_staff'
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        [ValidatePattern('^[^\\/:*?"<>|]{1,80}$')]
        [string]$Name,

        [string[]]$FullControl = @(),
        [string[]]$Modify = @(),
        [string[]]$ReadAndExecute = @(),

        [string[]]$HomeFolderRoot = @(),

        [bool]$AccessBasedEnumeration = $true,

        [switch]$EncryptData,

        [string]$Description
    )

    Assert-ModuleAvailable -Name SmbShare

    if (-not $PSCmdlet.ShouldProcess("$Name -> $Path", 'Create share and set NTFS ACL')) { return }

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -ItemType Directory -Force | Out-Null
    }

    $inherit = [System.Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit'
    $none    = [System.Security.AccessControl.InheritanceFlags]::None
    $prop    = [System.Security.AccessControl.PropagationFlags]::None
    $ioOnly  = [System.Security.AccessControl.PropagationFlags]::InheritOnly
    $allow   = [System.Security.AccessControl.AccessControlType]::Allow
    $rule = {
        param($id, $rights, $inh = $inherit, $p = $prop)
        [System.Security.AccessControl.FileSystemAccessRule]::new($id, [System.Security.AccessControl.FileSystemRights]$rights, $inh, $p, $allow)
    }

    $acl = [System.Security.AccessControl.DirectorySecurity]::new()
    $acl.SetAccessRuleProtection($true, $false)
    $acl.SetOwner([System.Security.Principal.NTAccount]'BUILTIN\Administrators')
    $acl.AddAccessRule((& $rule 'NT AUTHORITY\SYSTEM' 'FullControl'))
    $acl.AddAccessRule((& $rule 'BUILTIN\Administrators' 'FullControl'))
    foreach ($g in $FullControl)    { $acl.AddAccessRule((& $rule $g 'FullControl')) }
    foreach ($g in $Modify)         { $acl.AddAccessRule((& $rule $g 'Modify')) }
    foreach ($g in $ReadAndExecute) { $acl.AddAccessRule((& $rule $g 'ReadAndExecute')) }
    if ($HomeFolderRoot) {
        $acl.AddAccessRule((& $rule 'CREATOR OWNER' 'FullControl' $inherit $ioOnly))
        foreach ($g in $HomeFolderRoot) {
            $acl.AddAccessRule((& $rule $g 'ReadAndExecute, AppendData' $none $prop))  # list root + create own folder
        }
    }
    Set-Acl -LiteralPath $Path -AclObject $acl

    $existing = Get-SmbShare -Name $Name -ErrorAction SilentlyContinue
    if (-not $existing) {
        $smb = @{
            Name                  = $Name
            Path                  = $Path
            FullAccess            = 'NT AUTHORITY\Authenticated Users'
            FolderEnumerationMode = if ($AccessBasedEnumeration) { 'AccessBased' } else { 'Unrestricted' }
            EncryptData           = [bool]$EncryptData
        }
        if ($Description) { $smb.Description = $Description }
        New-SmbShare @smb | Out-Null
    }
    else {
        Write-Warning "Share '$Name' already exists; NTFS ACL updated, share settings unchanged."
    }

    [pscustomobject]@{
        Name           = $Name
        Path           = $Path
        FullControl    = $FullControl
        Modify         = $Modify
        ReadAndExecute = $ReadAndExecute
        HomeFolderRoot = $HomeFolderRoot
        ABE            = $AccessBasedEnumeration
        Encrypted      = [bool]$EncryptData
    }
}
