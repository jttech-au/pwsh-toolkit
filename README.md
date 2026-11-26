# pwsh-toolkit

[![ci](https://github.com/jttech-au/pwsh-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/jttech-au/pwsh-toolkit/actions/workflows/ci.yml)

`JTTech.SysAdmin` is a PowerShell 7 module for Windows systems administration: Active Directory hygiene, endpoint maintenance, Hyper-V lab builds, file shares and WSUS.

## Install

```powershell
git clone https://github.com/jttech-au/pwsh-toolkit.git
Import-Module ./pwsh-toolkit/src/JTTech.SysAdmin -Force
Get-Command -Module JTTech.SysAdmin
```

Requires PowerShell 7.2+. AD functions need RSAT, Hyper-V functions need the Hyper-V module, and WSUS functions need the UpdateServices API. These dependencies load only when a function needs them.

## Functions

| Area | Function | Purpose |
|---|---|---|
| AD | `Get-StaleADComputer` | Computers with no logon or password rotation in N days |
| AD | `Get-StaleADUser` | Users with no logon or password change in N days (new starters excluded) |
| AD | `Disable-StaleADObject` | Disable, tag the description, and move to a quarantine OU (pipeline) |
| AD | `Set-ADUserMailFromSamAccountName` | Set `mail` = sam@domain for users in an OU |
| AD | `Set-ADUserThumbnailPhoto` | Bulk-set user photos from CSV, with size checks |
| AD | `Reset-ADUserPassword` | Bulk password reset with a SecureString; nothing is echoed |
| AD | `Get-ADComputerWindowsRelease` | Windows release per computer (e.g. "Windows 11 24H2") |
| AD | `Grant-ComputerObjectPermission` | Least-privilege delegation for a domain-join or deployment account |
| AD | `Move-FsmoRole` | Graceful FSMO transfer |
| Endpoint | `Get-InstalledApplication` | Installed apps from the registry (no `Win32_Product`) |
| Endpoint | `Uninstall-Application` | Silent uninstall for MSI and EXE packages, with exit codes |
| Endpoint | `Get-SystemInventory` | Hardware, OS, TPM and Secure Boot record via CIM, local or remote |
| Endpoint | `Add-SystemInventoryRecord` | Append to a shared CSV with file locking (logon or startup script) |
| Endpoint | `Reset-WindowsUpdateComponent` | Modern Windows Update client reset |
| Endpoint | `Remove-UnprovisionedAppxPackage` | Pre-sysprep Appx cleanup (task-sequence aware) |
| Endpoint | `Export-DeviceDriver` / `Install-DriverPackage` | Build and apply per-model driver packs |
| Hyper-V | `New-LabVM` / `Remove-LabVM` | Gen2 VMs with Secure Boot and optional vTPM / teardown |
| File server | `New-SecureSmbShare` | Share plus NTFS ACL in one call (ABE, optional encryption) |
| File server | `Get-FolderSize` | Folder or per-subfolder size report |
| WSUS | `Invoke-WsusMaintenance` | Cleanup plus rule-based declines (WSUS is deprecated; plan for WUfB/Autopatch) |

Every state-changing function supports `-WhatIf` and `-Confirm`. Run `Get-Help <Function> -Full` for parameters and examples.

```powershell
# Quarantine computers idle for 180 days: preview first
Get-StaleADComputer -DaysInactive 180 |
    Disable-StaleADObject -TargetPath 'OU=Disabled,DC=contoso,DC=com' -WhatIf

# Remove QuickTime anywhere it still exists
Get-InstalledApplication -Name 'QuickTime*' | Uninstall-Application -Confirm:$false
```

## Development

```powershell
Install-PSResource Pester, PSScriptAnalyzer -TrustRepository
Invoke-ScriptAnalyzer -Path ./src -Recurse -Settings ./PSScriptAnalyzerSettings.psd1
Invoke-Pester ./tests -Output Detailed
```

CI runs lint, Pester (Windows and Linux) and a gitleaks history scan on every push and PR. See `CLAUDE.md` for conventions.

## Credits
- `Remove-UnprovisionedAppxPackage` is adapted from *RemoveUserApps.ps1* by Michael Niehaus.
- `Grant-ComputerObjectPermission` is adapted from *Configure-OUPermissions.ps1* by Mikael Nyström and Johan Arwidmark.

## License
MIT
