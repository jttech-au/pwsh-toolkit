function Get-UninstallCommand {
    <#
    .SYNOPSIS
        Builds a silent uninstall command (file + arguments) from uninstall registry data.
    .DESCRIPTION
        Pure function so it can be unit tested. Rules, in order:
          1. MSI product code anywhere in UninstallString -> msiexec /x {GUID} /qn /norestart
          2. QuietUninstallString present                  -> use it as-is
          3. EXE UninstallString + -SilentArgument         -> exe + supplied switches
          4. Otherwise                                     -> throw (no silent method known)
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()][AllowEmptyString()]
        [string]$UninstallString,

        [AllowNull()][AllowEmptyString()]
        [string]$QuietUninstallString,

        [string]$SilentArgument
    )

    $guidPattern = '\{[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}\}'

    if ($UninstallString -match 'msiexec' -and $UninstallString -match $guidPattern) {
        return [pscustomobject]@{
            FilePath     = 'msiexec.exe'
            ArgumentList = "/x $($Matches[0]) /qn /norestart"
        }
    }

    $split = {
        param([string]$CommandLine)
        if ($CommandLine -match '^\s*"([^"]+)"\s*(.*)$') {
            return @($Matches[1], $Matches[2].Trim())
        }
        if ($CommandLine -match '^\s*(.+?\.exe)\s*(.*)$') {
            return @($Matches[1], $Matches[2].Trim())
        }
        return @($CommandLine.Trim(), '')
    }

    if (-not [string]::IsNullOrWhiteSpace($QuietUninstallString)) {
        $file, $argList = & $split $QuietUninstallString
        return [pscustomobject]@{ FilePath = $file; ArgumentList = $argList }
    }

    if (-not [string]::IsNullOrWhiteSpace($UninstallString) -and $SilentArgument) {
        $file, $argList = & $split $UninstallString
        return [pscustomobject]@{
            FilePath     = $file
            ArgumentList = ("$argList $SilentArgument").Trim()
        }
    }

    throw "No silent uninstall method: not MSI, no QuietUninstallString, and no -SilentArgument supplied. UninstallString: '$UninstallString'"
}
