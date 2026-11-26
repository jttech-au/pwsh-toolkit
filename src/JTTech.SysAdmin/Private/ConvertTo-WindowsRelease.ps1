function ConvertTo-WindowsRelease {
    <#
    .SYNOPSIS
        Maps an OS name + build number to a friendly Windows release (e.g. "Windows 11 24H2").
    .DESCRIPTION
        Pure function - no system calls - so it is unit tested. Update the tables when
        Microsoft ships a new feature update.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$OperatingSystem,

        [Parameter(Mandatory)]
        [int]$Build
    )

    $server = @{
        14393 = 'Windows Server 2016'
        17763 = 'Windows Server 2019'
        20348 = 'Windows Server 2022'
        26100 = 'Windows Server 2025'
    }
    $client11 = @{
        22000 = 'Windows 11 21H2'
        22621 = 'Windows 11 22H2'
        22631 = 'Windows 11 23H2'
        26100 = 'Windows 11 24H2'
        26200 = 'Windows 11 25H2'
    }
    $client10 = @{
        10240 = 'Windows 10 1507'
        14393 = 'Windows 10 1607'
        17763 = 'Windows 10 1809'
        19041 = 'Windows 10 2004'
        19042 = 'Windows 10 20H2'
        19043 = 'Windows 10 21H1'
        19044 = 'Windows 10 21H2'
        19045 = 'Windows 10 22H2'
    }

    if ($OperatingSystem -match 'Server' -and $server.ContainsKey($Build)) { return $server[$Build] }
    if ($Build -ge 22000 -and $client11.ContainsKey($Build))               { return $client11[$Build] }
    if ($client10.ContainsKey($Build))                                     { return $client10[$Build] }
    if ($Build -eq 9600) { return 'Windows 8.1 / Server 2012 R2 (unsupported)' }
    if ($Build -eq 7601) { return 'Windows 7 / Server 2008 R2 (unsupported)' }

    return "Unknown (build $Build)"
}
