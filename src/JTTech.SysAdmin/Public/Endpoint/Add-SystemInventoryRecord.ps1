function Add-SystemInventoryRecord {
    <#
    .SYNOPSIS
        Appends this computer's inventory to a shared CSV if its serial is not already present.
    .DESCRIPTION
        Intended for logon/startup scripts writing to a central share. Opens the CSV with an
        exclusive lock and retries, so many clients writing at once do not corrupt it.
        With -IncludeUser the signed-in user is added (user-to-device mapping) and the
        de-duplication key becomes serial + user.

        For Intune-managed devices prefer Intune's own hardware inventory / Graph reports;
        this is for on-prem or unmanaged fleets.
    .PARAMETER Path
        CSV path, e.g. \\fileserver\audit$\inventory.csv. Created with headers if missing.
    .PARAMETER IncludeUser
        Record the current user and de-duplicate on serial + user.
    .EXAMPLE
        Add-SystemInventoryRecord -Path '\\fs01\audit$\inventory.csv'
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [switch]$IncludeUser,

        [ValidateRange(1, 120)]
        [int]$RetrySeconds = 30
    )

    $inv = Get-SystemInventory -ErrorAction Stop
    $record = [ordered]@{
        ComputerName = $inv.ComputerName
        Manufacturer = $inv.Manufacturer
        Model        = $inv.Model
        SerialNumber = $inv.SerialNumber
        Release      = $inv.Release
        CPU          = $inv.CPU
        MemoryGB     = $inv.MemoryGB
        BIOSVersion  = $inv.BIOSVersion
        CollectedAt  = $inv.CollectedAt.ToString('s')
    }
    if ($IncludeUser) { $record.UserName = "$env:USERDOMAIN\$env:USERNAME" }

    $key = if ($IncludeUser) { "$($record.SerialNumber)|$($record.UserName)" } else { $record.SerialNumber }
    $headers = $record.Keys -join ','
    $line = ([pscustomobject]$record | ConvertTo-Csv -NoTypeInformation)[1]

    if (-not $PSCmdlet.ShouldProcess($Path, "Add inventory record for $($record.ComputerName)")) { return }

    $deadline = (Get-Date).AddSeconds($RetrySeconds)
    while ($true) {
        try {
            $stream = [System.IO.File]::Open($Path, 'OpenOrCreate', 'ReadWrite', 'None')
            break
        }
        catch [System.IO.IOException] {
            if ((Get-Date) -gt $deadline) { throw "Could not lock $Path within $RetrySeconds s" }
            Start-Sleep -Milliseconds (Get-Random -Minimum 200 -Maximum 800)
        }
    }

    try {
        $reader = [System.IO.StreamReader]::new($stream, [System.Text.Encoding]::UTF8, $true, 4096, $true)
        $content = $reader.ReadToEnd()
        $reader.Dispose()

        $existing = if ($content.Trim()) { $content | ConvertFrom-Csv } else { @() }
        $present = $existing | Where-Object {
            $k = if ($IncludeUser) { "$($_.SerialNumber)|$($_.UserName)" } else { $_.SerialNumber }
            $k -eq $key
        }
        if ($present) {
            Write-Verbose "Record for $key already present"
            return
        }

        $writer = [System.IO.StreamWriter]::new($stream, [System.Text.UTF8Encoding]::new($false), 4096, $true)
        $stream.Seek(0, 'End') | Out-Null
        if (-not $content.Trim()) { $writer.WriteLine($headers) }
        elseif (-not $content.EndsWith("`n")) { $writer.WriteLine() }
        $writer.WriteLine($line)
        $writer.Dispose()
        Write-Verbose "Added record for $key"
    }
    finally {
        $stream.Dispose()
    }
}
