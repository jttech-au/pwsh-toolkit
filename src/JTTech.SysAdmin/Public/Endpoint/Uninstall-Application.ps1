function Uninstall-Application {
    <#
    .SYNOPSIS
        Silently uninstalls applications returned by Get-InstalledApplication.
    .DESCRIPTION
        MSI products are removed with msiexec /x {ProductCode} /qn /norestart.
        EXE uninstallers use QuietUninstallString, or UninstallString + -SilentArgument.
        Returns the exit code per app; 0 and 3010 (reboot required) count as success.
        For fleet use, wrap in a PSADT v4 package or Intune remediation rather than
        running ad hoc.
    .PARAMETER InputObject
        Objects from Get-InstalledApplication.
    .PARAMETER SilentArgument
        Switches for EXE uninstallers without a QuietUninstallString (e.g. '/S', '/verysilent').
    .EXAMPLE
        Get-InstalledApplication -Name 'QuickTime*' | Uninstall-Application -WhatIf
    .EXAMPLE
        Get-InstalledApplication -Name 'PaperCut MF Client' | Uninstall-Application -SilentArgument '/verysilent'
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [PSTypeName('JTTech.InstalledApplication')]
        [pscustomobject]$InputObject,

        [string]$SilentArgument,

        [ValidateRange(1, 7200)]
        [int]$TimeoutSeconds = 1800
    )

    process {
        $app = $InputObject
        $result = [pscustomobject]@{
            DisplayName = $app.DisplayName
            Version     = $app.DisplayVersion
            ExitCode    = $null
            Succeeded   = $false
            Error       = $null
        }

        try {
            $cmd = Get-UninstallCommand -UninstallString $app.UninstallString `
                -QuietUninstallString $app.QuietUninstallString -SilentArgument $SilentArgument

            if (-not $PSCmdlet.ShouldProcess("$($app.DisplayName) $($app.DisplayVersion)", "$($cmd.FilePath) $($cmd.ArgumentList)")) { return }

            $proc = Start-Process -FilePath $cmd.FilePath -ArgumentList $cmd.ArgumentList -PassThru -WindowStyle Hidden
            if (-not $proc.WaitForExit($TimeoutSeconds * 1000)) {
                throw "Timed out after $TimeoutSeconds s"
            }
            $result.ExitCode  = $proc.ExitCode
            $result.Succeeded = $proc.ExitCode -in 0, 1605, 3010   # 1605 = not installed
        }
        catch {
            $result.Error = $_.Exception.Message
            Write-Warning "$($app.DisplayName): $($result.Error)"
        }
        $result
    }
}
