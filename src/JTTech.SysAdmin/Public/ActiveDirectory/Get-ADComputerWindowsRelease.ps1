function Get-ADComputerWindowsRelease {
    <#
    .SYNOPSIS
        Reports the Windows release (e.g. "Windows 11 24H2") of AD computers.
    .DESCRIPTION
        Parses operatingSystemVersion ("10.0 (26100)") and maps the build to a friendly
        release name. Useful for finding devices on unsupported builds before migration.
    .PARAMETER SearchBase
        OU distinguished name to search. Defaults to the whole domain.
    .PARAMETER Release
        Filter output to releases matching this wildcard, e.g. 'Windows 10*'.
    .EXAMPLE
        Get-ADComputerWindowsRelease | Group-Object Release | Sort-Object Count -Descending
    .EXAMPLE
        Get-ADComputerWindowsRelease -Release 'Windows 10*' | Export-Csv .\win10.csv -NoTypeInformation
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [string]$SearchBase,

        [string]$Release = '*',

        [string]$Server
    )

    Assert-ModuleAvailable -Name ActiveDirectory

    $params = @{
        Filter     = "OperatingSystem -like 'Windows*'"
        Properties = 'OperatingSystem', 'OperatingSystemVersion', 'LastLogonDate'
    }
    if ($SearchBase) { $params.SearchBase = $SearchBase }
    if ($Server)     { $params.Server = $Server }

    Get-ADComputer @params | ForEach-Object {
        $build = 0
        if ($_.OperatingSystemVersion -match '\((\d+)\)') { $build = [int]$Matches[1] }
        $name = ConvertTo-WindowsRelease -OperatingSystem $_.OperatingSystem -Build $build

        if ($name -like $Release) {
            [pscustomobject]@{
                Name            = $_.Name
                Release         = $name
                Build           = $build
                OperatingSystem = $_.OperatingSystem
                Enabled         = $_.Enabled
                LastLogonDate   = $_.LastLogonDate
            }
        }
    } | Sort-Object Build, Name
}
