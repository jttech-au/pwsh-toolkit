#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

BeforeAll {
    $ManifestPath = Join-Path $PSScriptRoot '../../src/JTTech.SysAdmin/JTTech.SysAdmin.psd1'
    Get-Module JTTech.SysAdmin | Remove-Module -Force
    Import-Module $ManifestPath -Force -ErrorAction Stop

    $root = Join-Path $TestDrive 'data'
    $big   = Join-Path $root 'big'
    $small = Join-Path $root 'small'
    New-Item -Path $big, $small, (Join-Path $root 'empty') -ItemType Directory -Force | Out-Null
    [System.IO.File]::WriteAllBytes((Join-Path $big 'a.bin'),   [byte[]]::new(3000))
    [System.IO.File]::WriteAllBytes((Join-Path $big 'b.bin'),   [byte[]]::new(2000))
    [System.IO.File]::WriteAllBytes((Join-Path $small 'c.bin'), [byte[]]::new(100))
}

Describe 'Get-FolderSize' {
    It 'totals all files recursively' {
        $r = Get-FolderSize -Path $root
        $r.SizeBytes | Should -Be 5100
        $r.FileCount | Should -Be 3
    }

    It 'reports subfolders largest first, including empty ones' {
        $r = Get-FolderSize -Path $root -Subfolders
        $r.Count              | Should -Be 3
        (Split-Path $r[0].Path -Leaf) | Should -Be 'big'
        $r[0].SizeBytes       | Should -Be 5000
        ($r | Where-Object { $_.Path -like '*empty' }).SizeBytes | Should -Be 0
    }

    It 'accepts pipeline input from Get-Item' {
        (Get-Item $small | Get-FolderSize).SizeBytes | Should -Be 100
    }

    It 'writes a non-terminating error for a missing path' {
        { Get-FolderSize -Path (Join-Path $TestDrive 'nope') -ErrorAction Stop } | Should -Throw '*Not a folder*'
    }
}
