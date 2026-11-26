function Install-DriverPackage {
    <#
    .SYNOPSIS
        Adds and installs every .inf under a folder to the driver store with pnputil.
    .PARAMETER Path
        Folder containing driver packages (searched recursively).
    .EXAMPLE
        Install-DriverPackage -Path 'C:\Drivers\Dell Inc\Latitude 7450' -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ Test-Path -LiteralPath $_ -PathType Container })]
        [string]$Path
    )

    $infCount = @(Get-ChildItem -LiteralPath $Path -Filter *.inf -Recurse -File).Count
    if ($infCount -eq 0) { Write-Warning "No .inf files under $Path"; return }

    if ($PSCmdlet.ShouldProcess($Path, "pnputil /add-driver ($infCount inf files)")) {
        $output = & pnputil.exe /add-driver (Join-Path $Path '*.inf') /subdirs /install
        # 0 = success, 3010 = success, reboot required; 259 = no more items (nothing new)
        if ($LASTEXITCODE -notin 0, 259, 3010) { throw "pnputil exited $LASTEXITCODE`n$($output -join "`n")" }
        $output | Write-Verbose
        [pscustomobject]@{ Path = $Path; InfFiles = $infCount; ExitCode = $LASTEXITCODE; RebootRequired = ($LASTEXITCODE -eq 3010) }
    }
}
