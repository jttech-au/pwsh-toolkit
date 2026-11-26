function Remove-LabVM {
    <#
    .SYNOPSIS
        Turns off and deletes a Hyper-V VM and its virtual disks.
    .DESCRIPTION
        Destructive and irreversible - removes the VM configuration and every VHDX attached
        to it. Checkpoints (AVHDX) are removed by Remove-VM. Use -WhatIf first.
    .PARAMETER Name
        VM name(s).
    .EXAMPLE
        Remove-LabVM -Name LAB-W11-TEST -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [string[]]$Name
    )

    begin { Assert-ModuleAvailable -Name Hyper-V }

    process {
        foreach ($vmName in $Name) {
            $vm = Get-VM -Name $vmName -ErrorAction SilentlyContinue
            if (-not $vm) { Write-Warning "VM '$vmName' not found."; continue }

            $disks = @($vm | Get-VMHardDiskDrive | Select-Object -ExpandProperty Path)
            if (-not $PSCmdlet.ShouldProcess($vmName, "Delete VM and $($disks.Count) disk(s)")) { continue }

            if ($vm.State -ne 'Off') { Stop-VM -VM $vm -TurnOff -Force }
            Remove-VM -VM $vm -Force
            foreach ($d in $disks) {
                if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Force }
            }
            Write-Verbose "Removed $vmName"
        }
    }
}
