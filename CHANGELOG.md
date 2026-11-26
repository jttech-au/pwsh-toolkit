# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versioning: [SemVer](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-11-27
### Added
- Initial `JTTech.SysAdmin` module, consolidating the legacy flat script collection into 22 parameterised, documented functions that support `-WhatIf`.
- Pester tests (manifest, help, ShouldProcess, unit tests for pure logic) and PSScriptAnalyzer settings.
- GitHub Actions CI: lint, Pester on Windows and Linux, gitleaks history scan.

### Changed (compared with the legacy scripts)
- WMI replaced with CIM. `Win32_Product` replaced with uninstall-registry reads.
- Hardcoded passwords, paths, OUs, servers and domains replaced with parameters.
- The Windows Update reset no longer re-registers legacy DLLs and triggers `UsoClient StartScan` instead.
- Share creation sets NTFS ACLs through .NET instead of TAKEOWN/icacls chains, with ABE on by default.
