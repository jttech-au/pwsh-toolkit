function Get-SystemInventory {
    <#
    .SYNOPSIS
        Returns a hardware/OS inventory record for local or remote Windows computers.
    .DESCRIPTION
        Uses CIM (WinRM) - not the deprecated Get-WmiObject. One object per computer with
        manufacturer, model, serial, BIOS, OS build/release, CPU, RAM, TPM and Secure Boot.
    .PARAMETER ComputerName
        Target computers. Default: local machine.
    .EXAMPLE
        Get-SystemInventory
    .EXAMPLE
        'PC01','PC02' | Get-SystemInventory | Export-Csv .\inventory.csv -NoTypeInformation
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Name', 'CN')]
        [string[]]$ComputerName = $env:COMPUTERNAME
    )

    process {
        foreach ($computer in $ComputerName) {
            $session = $null
            try {
                $isLocal = $computer -in @($env:COMPUTERNAME, 'localhost', '.')
                $cim = @{ ErrorAction = 'Stop' }
                if (-not $isLocal) {
                    $session = New-CimSession -ComputerName $computer -ErrorAction Stop
                    $cim.CimSession = $session
                }

                $cs   = Get-CimInstance -ClassName Win32_ComputerSystem @cim
                $bios = Get-CimInstance -ClassName Win32_BIOS @cim
                $os   = Get-CimInstance -ClassName Win32_OperatingSystem @cim
                $cpu  = Get-CimInstance -ClassName Win32_Processor @cim | Select-Object -First 1
                $tpm  = Get-CimInstance -Namespace 'root/cimv2/Security/MicrosoftTpm' -ClassName Win32_Tpm @cim -ErrorAction SilentlyContinue

                $secureBoot = $null
                try {
                    $sb = Get-CimInstance -Namespace 'root/Microsoft/Windows/HardwareManagement' -ClassName MS_SystemInformation @cim -ErrorAction Stop
                    $secureBoot = $sb.SecureBootEnabled
                }
                catch { $secureBoot = $null }

                [pscustomobject]@{
                    PSTypeName      = 'JTTech.SystemInventory'
                    ComputerName    = $cs.Name
                    Manufacturer    = $cs.Manufacturer
                    Model           = $cs.Model
                    SerialNumber    = $bios.SerialNumber
                    BIOSVersion     = $bios.SMBIOSBIOSVersion
                    BIOSReleaseDate = $bios.ReleaseDate
                    OperatingSystem = $os.Caption
                    Build           = [int]$os.BuildNumber
                    Release         = ConvertTo-WindowsRelease -OperatingSystem $os.Caption -Build ([int]$os.BuildNumber)
                    Architecture    = $os.OSArchitecture
                    CPU             = $cpu.Name.Trim()
                    MemoryGB        = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
                    TpmVersion      = if ($tpm) { ($tpm.SpecVersion -split ',')[0] } else { $null }
                    SecureBoot      = $secureBoot
                    LastBoot        = $os.LastBootUpTime
                    CollectedAt     = Get-Date
                }
            }
            catch {
                Write-Error -Message "${computer}: $($_.Exception.Message)"
            }
            finally {
                if ($session) { Remove-CimSession -CimSession $session }
            }
        }
    }
}
