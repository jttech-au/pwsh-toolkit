@{
    RootModule           = 'JTTech.SysAdmin.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = '6f1d2b7e-3c4a-4e8f-9b21-7d5a0c9e4f13'
    Author               = 'JT Tech'
    CompanyName          = 'JT Tech'
    Copyright            = '(c) JT Tech. MIT License.'
    Description          = 'Windows systems administration toolkit: Active Directory hygiene, endpoint maintenance, Hyper-V lab builds, file shares and WSUS.'
    PowerShellVersion    = '7.2'
    CompatiblePSEditions = @('Core')

    FunctionsToExport    = @(
        # Active Directory
        'Get-StaleADComputer'
        'Get-StaleADUser'
        'Disable-StaleADObject'
        'Set-ADUserMailFromSamAccountName'
        'Set-ADUserThumbnailPhoto'
        'Reset-ADUserPassword'
        'Get-ADComputerWindowsRelease'
        'Grant-ComputerObjectPermission'
        'Move-FsmoRole'
        # Endpoint
        'Get-InstalledApplication'
        'Uninstall-Application'
        'Get-SystemInventory'
        'Add-SystemInventoryRecord'
        'Reset-WindowsUpdateComponent'
        'Remove-UnprovisionedAppxPackage'
        'Export-DeviceDriver'
        'Install-DriverPackage'
        # Hyper-V
        'New-LabVM'
        'Remove-LabVM'
        # File server
        'New-SecureSmbShare'
        'Get-FolderSize'
        # WSUS
        'Invoke-WsusMaintenance'
    )
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @()

    PrivateData          = @{
        PSData = @{
            Tags         = @('ActiveDirectory', 'HyperV', 'Windows', 'SysAdmin', 'Intune', 'WSUS')
            LicenseUri   = 'https://github.com/jttech-au/pwsh-toolkit/blob/main/LICENSE'
            ProjectUri   = 'https://github.com/jttech-au/pwsh-toolkit'
            ReleaseNotes = 'Initial module: consolidated from the legacy PowerShell scripts repo.'
        }
    }
}
