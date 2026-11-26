function Export-DeviceDriver {
    <#
    .SYNOPSIS
        Exports third-party drivers from the running OS into a per-model folder.
    .DESCRIPTION
        Wraps Export-WindowsDriver -Online. By default printer driver packages (prn*.inf
        folders) are removed so the result is suitable for a WinPE / OS-deployment driver pack.
    .PARAMETER Destination
        Root folder. Drivers go to <Destination>\<Manufacturer>\<Model>.
    .PARAMETER IncludePrinterDrivers
        Keep printer driver packages.
    .EXAMPLE
        Export-DeviceDriver -Destination D:\DriverPacks
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([System.IO.DirectoryInfo])]
    param(
        [string]$Destination = 'C:\Drivers',

        [switch]$IncludePrinterDrivers
    )

    $cs = Get-CimInstance -ClassName Win32_ComputerSystem
    $safe = { param($s) ($s -replace '[\\/:*?"<>|]', '_').Trim() }
    $target = Join-Path -Path $Destination -ChildPath (Join-Path (& $safe $cs.Manufacturer) (& $safe $cs.Model))

    if (-not $PSCmdlet.ShouldProcess($target, 'Export third-party drivers')) { return }

    New-Item -Path $target -ItemType Directory -Force | Out-Null
    Export-WindowsDriver -Online -Destination $target -ErrorAction Stop | Out-Null

    if (-not $IncludePrinterDrivers) {
        Get-ChildItem -LiteralPath $target -Directory -Filter 'prn*' | Remove-Item -Recurse -Force
    }
    Get-Item -LiteralPath $target
}
