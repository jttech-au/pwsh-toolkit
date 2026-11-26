function Get-InstalledApplication {
    <#
    .SYNOPSIS
        Lists installed applications from the uninstall registry keys (fast, side-effect free).
    .DESCRIPTION
        Reads HKLM (64- and 32-bit) and optionally HKCU uninstall keys. Never uses
        Win32_Product, which is slow and triggers an MSI consistency check/repair on every
        package. Output pipes straight into Uninstall-Application.
    .PARAMETER Name
        Wildcard filter on DisplayName. Default '*'.
    .PARAMETER IncludeUser
        Also read the current user's HKCU uninstall key.
    .EXAMPLE
        Get-InstalledApplication -Name '*QuickTime*'
    .EXAMPLE
        Get-InstalledApplication | Export-Csv "$env:TEMP\apps.csv" -NoTypeInformation
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [SupportsWildcards()]
        [string]$Name = '*',

        [switch]$IncludeUser
    )

    $keys = @(
        @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall';             Scope = 'Machine'; Arch = 'x64' }
        @{ Path = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'; Scope = 'Machine'; Arch = 'x86' }
    )
    if ($IncludeUser) {
        $keys += @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'; Scope = 'User'; Arch = '' }
    }

    foreach ($key in $keys) {
        if (-not (Test-Path -LiteralPath $key.Path)) { continue }
        Get-ChildItem -LiteralPath $key.Path -ErrorAction SilentlyContinue | ForEach-Object {
            $p = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
            if (-not $p.DisplayName -or $p.SystemComponent -eq 1 -or $p.ParentKeyName) { return }
            if ($p.DisplayName -notlike $Name) { return }

            [pscustomobject]@{
                PSTypeName           = 'JTTech.InstalledApplication'
                DisplayName          = $p.DisplayName
                DisplayVersion       = $p.DisplayVersion
                Publisher            = $p.Publisher
                InstallDate          = $p.InstallDate
                Scope                = $key.Scope
                Architecture         = $key.Arch
                IsMsi                = [bool]$p.WindowsInstaller
                ProductCode          = if ($p.WindowsInstaller) { $_.PSChildName } else { $null }
                UninstallString      = $p.UninstallString
                QuietUninstallString = $p.QuietUninstallString
                RegistryKey          = $_.Name
            }
        }
    }
}
