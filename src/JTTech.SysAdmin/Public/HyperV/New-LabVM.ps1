function New-LabVM {
    <#
    .SYNOPSIS
        Creates a Generation 2 Hyper-V VM with current defaults (Secure Boot, optional vTPM).
    .DESCRIPTION
        Creates the VM, dynamic OS disk, optional data disk, attaches the ISO and sets it as
        first boot device, configures dynamic memory, production checkpoints and automatic
        start/stop. Accepts multiple names (e.g. building a lab of DCs/file servers).
    .PARAMETER Name
        One or more VM names.
    .PARAMETER Path
        Root folder for VM configuration and disks.
    .PARAMETER SwitchName
        Virtual switch to connect.
    .PARAMETER IsoPath
        Installation media to attach and boot from.
    .PARAMETER SecureBootTemplate
        MicrosoftWindows (Windows guests) or MicrosoftUEFICertificateAuthority (most Linux).
    .PARAMETER EnableTpm
        Add a virtual TPM (required for Windows 11 / Server 2025 BitLocker scenarios).
    .EXAMPLE
        New-LabVM -Name LAB-DC01 -Path D:\VMs -SwitchName Ext -IsoPath D:\ISO\server2025.iso -EnableTpm
    .EXAMPLE
        'LAB-FS01' | New-LabVM -Path D:\VMs -SwitchName Ext -IsoPath D:\ISO\server2025.iso -DataDiskSize 500GB -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.HyperV.PowerShell.VirtualMachine')]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [string[]]$Name,

        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        [string]$SwitchName,

        [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
        [string]$IsoPath,

        [ValidateRange(1, 64)]
        [int]$ProcessorCount = 2,

        [uint64]$MemoryStartupBytes = 4GB,
        [uint64]$MemoryMinimumBytes = 2GB,
        [uint64]$MemoryMaximumBytes = 8GB,

        [uint64]$OsDiskSize = 127GB,
        [uint64]$DataDiskSize,

        [ValidateSet('MicrosoftWindows', 'MicrosoftUEFICertificateAuthority')]
        [string]$SecureBootTemplate = 'MicrosoftWindows',

        [switch]$EnableTpm,

        [ValidateSet('Nothing', 'Start', 'StartIfRunning')]
        [string]$AutomaticStartAction = 'StartIfRunning',

        [ValidateRange(0, 3600)]
        [int]$AutomaticStartDelay = 60
    )

    begin {
        Assert-ModuleAvailable -Name Hyper-V -InstallHint 'Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-Management-PowerShell'
    }

    process {
        foreach ($vmName in $Name) {
            if (Get-VM -Name $vmName -ErrorAction SilentlyContinue) {
                Write-Error "VM '$vmName' already exists."
                continue
            }
            if (-not $PSCmdlet.ShouldProcess($vmName, "Create Gen2 VM on '$SwitchName'")) { continue }

            $diskDir = Join-Path $Path "$vmName\Virtual Hard Disks"
            $osVhd   = Join-Path $diskDir "${vmName}_OS.vhdx"

            $vm = New-VM -Name $vmName -Path $Path -Generation 2 -MemoryStartupBytes $MemoryStartupBytes `
                -NewVHDPath $osVhd -NewVHDSizeBytes $OsDiskSize -SwitchName $SwitchName -ErrorAction Stop

            Set-VM -VM $vm -ProcessorCount $ProcessorCount -DynamicMemory `
                -MemoryMinimumBytes $MemoryMinimumBytes -MemoryMaximumBytes $MemoryMaximumBytes `
                -AutomaticStartAction $AutomaticStartAction -AutomaticStartDelay $AutomaticStartDelay `
                -AutomaticStopAction ShutDown -CheckpointType Production

            Set-VMFirmware -VM $vm -EnableSecureBoot On -SecureBootTemplate $SecureBootTemplate

            if ($DataDiskSize) {
                $dataVhd = Join-Path $diskDir "${vmName}_DATA.vhdx"
                New-VHD -Path $dataVhd -SizeBytes $DataDiskSize -Dynamic | Out-Null
                Add-VMHardDiskDrive -VM $vm -Path $dataVhd
            }

            if ($EnableTpm) {
                Set-VMKeyProtector -VM $vm -NewLocalKeyProtector
                Enable-VMTPM -VM $vm
            }

            if ($IsoPath) {
                $dvd = Add-VMDvdDrive -VM $vm -Path $IsoPath -Passthru
                Set-VMFirmware -VM $vm -FirstBootDevice $dvd
            }

            Get-VM -Name $vmName
        }
    }
}
