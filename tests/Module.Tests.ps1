#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

BeforeDiscovery {
    $script:ModuleRoot = Join-Path $PSScriptRoot '../src/JTTech.SysAdmin'
    $script:Manifest   = Import-PowerShellDataFile (Join-Path $ModuleRoot 'JTTech.SysAdmin.psd1')
    $script:Functions  = $Manifest.FunctionsToExport | ForEach-Object { @{ Name = $_ } }
}

BeforeAll {
    $ModuleRoot = Join-Path $PSScriptRoot '../src/JTTech.SysAdmin'
    $ManifestPath = Join-Path $ModuleRoot 'JTTech.SysAdmin.psd1'
    Get-Module JTTech.SysAdmin | Remove-Module -Force
    Import-Module $ManifestPath -Force -ErrorAction Stop
}

Describe 'Module manifest' {
    It 'is valid' {
        { Test-ModuleManifest -Path $ManifestPath -ErrorAction Stop } | Should -Not -Throw
    }

    It 'exports exactly the functions found in Public/' {
        $files = Get-ChildItem (Join-Path $ModuleRoot 'Public') -Filter *.ps1 -Recurse | ForEach-Object BaseName | Sort-Object
        $exported = (Get-Module JTTech.SysAdmin).ExportedFunctions.Keys | Sort-Object
        $exported | Should -Be $files
    }

    It 'does not export private helpers' {
        Get-Command -Module JTTech.SysAdmin -Name ConvertTo-WindowsRelease -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }
}

Describe '<Name>' -ForEach $Functions {
    BeforeAll {
        $cmd  = Get-Command -Name $Name -Module JTTech.SysAdmin
        $help = Get-Help -Name $Name -Full
    }

    It 'uses an approved verb' {
        $cmd.Verb | Should -BeIn (Get-Verb).Verb
    }

    It 'is an advanced function' {
        $cmd.CmdletBinding | Should -BeTrue
    }

    It 'has a synopsis' {
        $help.Synopsis | Should -Not -BeNullOrEmpty
        $help.Synopsis | Should -Not -Match "^\s*$Name\s*$"
    }

    It 'has at least one example' {
        @($help.Examples.Example).Count | Should -BeGreaterThan 0
    }

    It 'supports -WhatIf when its verb changes state' {
        $readOnly = 'Get', 'Test', 'Find', 'Measure', 'Export', 'ConvertTo'
        if ($cmd.Verb -notin $readOnly) {
            $cmd.Parameters.Keys | Should -Contain 'WhatIf'
        }
    }

    It 'has no plain-text password parameters' {
        $cmd.Parameters.Values |
            Where-Object { $_.Name -match 'Password' -and $_.ParameterType -eq [string] } |
            Should -BeNullOrEmpty
    }
}
