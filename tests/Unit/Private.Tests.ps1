#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

BeforeAll {
    $ManifestPath = Join-Path $PSScriptRoot '../../src/JTTech.SysAdmin/JTTech.SysAdmin.psd1'
    Get-Module JTTech.SysAdmin | Remove-Module -Force
    Import-Module $ManifestPath -Force -ErrorAction Stop
}

Describe 'ConvertTo-WindowsRelease' {
    It 'maps <Os> build <Build> to <Expected>' -ForEach @(
        @{ Os = 'Windows 11 Enterprise';            Build = 26200; Expected = 'Windows 11 25H2' }
        @{ Os = 'Windows 11 Education';             Build = 26100; Expected = 'Windows 11 24H2' }
        @{ Os = 'Windows 11 Pro';                   Build = 22631; Expected = 'Windows 11 23H2' }
        @{ Os = 'Windows 10 Education';             Build = 19045; Expected = 'Windows 10 22H2' }
        @{ Os = 'Windows Server 2025 Standard';     Build = 26100; Expected = 'Windows Server 2025' }
        @{ Os = 'Windows Server 2022 Datacenter';   Build = 20348; Expected = 'Windows Server 2022' }
        @{ Os = 'Windows Server 2019 Standard';     Build = 17763; Expected = 'Windows Server 2019' }
        @{ Os = 'Windows 10 Enterprise LTSC 2019';  Build = 17763; Expected = 'Windows 10 1809' }
        @{ Os = 'Windows 7 Professional';           Build = 7601;  Expected = 'Windows 7 / Server 2008 R2 (unsupported)' }
        @{ Os = '';                                 Build = 99999; Expected = 'Unknown (build 99999)' }
    ) {
        InModuleScope JTTech.SysAdmin -Parameters $_ {
            ConvertTo-WindowsRelease -OperatingSystem $Os -Build $Build | Should -Be $Expected
        }
    }
}

Describe 'Get-UninstallCommand' {
    It 'builds msiexec /x from an MSI /I uninstall string' {
        InModuleScope JTTech.SysAdmin {
            $r = Get-UninstallCommand -UninstallString 'MsiExec.exe /I{EA8CB806-C109-4700-96B4-F1F268E5036C}'
            $r.FilePath     | Should -Be 'msiexec.exe'
            $r.ArgumentList | Should -Be '/x {EA8CB806-C109-4700-96B4-F1F268E5036C} /qn /norestart'
        }
    }

    It 'prefers QuietUninstallString for EXE installers' {
        InModuleScope JTTech.SysAdmin {
            $r = Get-UninstallCommand -UninstallString '"C:\Program Files\App\uninst.exe"' `
                -QuietUninstallString '"C:\Program Files\App\uninst.exe" /S'
            $r.FilePath     | Should -Be 'C:\Program Files\App\uninst.exe'
            $r.ArgumentList | Should -Be '/S'
        }
    }

    It 'appends -SilentArgument to an unquoted EXE path' {
        InModuleScope JTTech.SysAdmin {
            $r = Get-UninstallCommand -UninstallString 'C:\Program Files (x86)\PaperCut MF Client\unins000.exe' -SilentArgument '/verysilent'
            $r.FilePath     | Should -Be 'C:\Program Files (x86)\PaperCut MF Client\unins000.exe'
            $r.ArgumentList | Should -Be '/verysilent'
        }
    }

    It 'keeps existing arguments and appends silent switches' {
        InModuleScope JTTech.SysAdmin {
            $r = Get-UninstallCommand -UninstallString '"C:\App\setup.exe" --uninstall' -SilentArgument '--quiet'
            $r.ArgumentList | Should -Be '--uninstall --quiet'
        }
    }

    It 'throws when no silent method is known' {
        InModuleScope JTTech.SysAdmin {
            { Get-UninstallCommand -UninstallString '"C:\App\uninst.exe"' } | Should -Throw '*No silent uninstall method*'
        }
    }
}
