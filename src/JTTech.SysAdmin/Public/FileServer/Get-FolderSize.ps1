function Get-FolderSize {
    <#
    .SYNOPSIS
        Reports total size and file count of a folder, or of each of its subfolders.
    .PARAMETER Path
        Folder(s) to measure.
    .PARAMETER Subfolders
        Report each immediate subfolder separately (largest first).
    .EXAMPLE
        Get-FolderSize -Path E:\Backup
    .EXAMPLE
        Get-FolderSize -Path '\\fs01\Users$' -Subfolders | Select-Object -First 20
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('FullName')]
        [string[]]$Path,

        [switch]$Subfolders
    )

    process {
        foreach ($p in $Path) {
            if (-not (Test-Path -LiteralPath $p -PathType Container)) {
                Write-Error "Not a folder: $p"
                continue
            }

            $targets = if ($Subfolders) { Get-ChildItem -LiteralPath $p -Directory -Force } else { Get-Item -LiteralPath $p -Force }

            $targets | ForEach-Object {
                $m = Get-ChildItem -LiteralPath $_.FullName -Recurse -File -Force -ErrorAction SilentlyContinue |
                    Measure-Object -Property Length -Sum
                    $bytes = [int64]($m.Sum ?? 0)
                    [pscustomobject]@{
                        Path      = $_.FullName
                        SizeBytes = $bytes
                        SizeGB    = [math]::Round($bytes / 1GB, 2)
                        FileCount = $m.Count
                    }
                } | Sort-Object SizeBytes -Descending
        }
    }
}
