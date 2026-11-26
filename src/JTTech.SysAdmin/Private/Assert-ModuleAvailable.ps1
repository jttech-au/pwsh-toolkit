function Assert-ModuleAvailable {
    <#
    .SYNOPSIS
        Imports a dependency module or throws a clear, actionable error.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [string]$InstallHint
    )

    if (Get-Module -Name $Name) { return }

    if (-not (Get-Module -Name $Name -ListAvailable)) {
        $hint = if ($InstallHint) { " $InstallHint" } else { '' }
        throw "Required module '$Name' is not installed.$hint"
    }
    Import-Module -Name $Name -ErrorAction Stop -Verbose:$false
}
