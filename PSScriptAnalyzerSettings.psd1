@{
    Severity     = @('Error', 'Warning', 'Information')
    ExcludeRules = @(
        # Write-Host is not used in module code; Write-Verbose / output objects instead.
    )
    Rules        = @{
        PSUseCompatibleSyntax          = @{ Enable = $true; TargetVersions = @('7.2') }
        PSPlaceOpenBrace               = @{ Enable = $true; OnSameLine = $true; NewLineAfter = $true; IgnoreOneLineBlock = $true }
        PSPlaceCloseBrace              = @{ Enable = $true; NoEmptyLineBefore = $false; IgnoreOneLineBlock = $true; NewLineAfter = $true }
        PSUseConsistentIndentation     = @{ Enable = $true; IndentationSize = 4; Kind = 'space' }
        PSAvoidUsingCmdletAliases      = @{ Enable = $true }
        PSAvoidUsingPlainTextForPassword = @{ Enable = $true }
        PSAvoidUsingConvertToSecureStringWithPlainText = @{ Enable = $true }
    }
}
