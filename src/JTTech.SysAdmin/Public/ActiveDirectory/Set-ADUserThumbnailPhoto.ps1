function Set-ADUserThumbnailPhoto {
    <#
    .SYNOPSIS
        Sets AD thumbnailPhoto for users from a CSV of SamAccountName,PhotoPath.
    .DESCRIPTION
        Validates each image exists and is within the AD limit (100 KB; aim for ~96x96 px,
        under 10 KB, JPEG). Works on PowerShell 7 (reads bytes with .NET, not -Encoding Byte).
    .PARAMETER CsvPath
        CSV with columns SamAccountName and PhotoPath.
    .EXAMPLE
        Set-ADUserThumbnailPhoto -CsvPath .\photos.csv -WhatIf

        photos.csv:
        SamAccountName,PhotoPath
        jdoe,C:\photos\jdoe.jpg
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
        [string]$CsvPath,

        [ValidateRange(1KB, 100KB)]
        [int]$MaxBytes = 100KB,

        [string]$Server
    )

    Assert-ModuleAvailable -Name ActiveDirectory
    $common = @{}
    if ($Server) { $common.Server = $Server }

    foreach ($row in Import-Csv -LiteralPath $CsvPath) {
        $result = [pscustomobject]@{ SamAccountName = $row.SamAccountName; Succeeded = $false; Error = $null }
        try {
            if (-not (Test-Path -LiteralPath $row.PhotoPath -PathType Leaf)) { throw "File not found: $($row.PhotoPath)" }
            $bytes = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $row.PhotoPath).ProviderPath)
            if ($bytes.Length -gt $MaxBytes) { throw "Image is $([math]::Round($bytes.Length/1KB,1)) KB; limit is $($MaxBytes/1KB) KB" }

            if ($PSCmdlet.ShouldProcess($row.SamAccountName, 'Set thumbnailPhoto')) {
                Set-ADUser -Identity $row.SamAccountName -Replace @{ thumbnailPhoto = $bytes } @common -ErrorAction Stop
                $result.Succeeded = $true
            }
        }
        catch {
            $result.Error = $_.Exception.Message
            Write-Warning "$($row.SamAccountName): $($result.Error)"
        }
        $result
    }
}
