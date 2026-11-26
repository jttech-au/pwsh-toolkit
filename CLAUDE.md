# CLAUDE.md: pwsh-toolkit

A PUBLIC repo containing the PowerShell 7 module `JTTech.SysAdmin` (src/JTTech.SysAdmin).

## Hard rules (public repo)
- **No environment-specific data, ever:** no real domains, OU paths, server names, IPs, school names or numbers, usernames, share paths or proxy hosts. Examples use `contoso.com`, `CONTOSO\grp_staff`, `\\fs01\share$` and `192.0.2.0/24`.
- **No secrets:** passwords are `[securestring]` parameters (prompt if absent), never literals, never written to output or logs. No `ConvertTo-SecureString -AsPlainText` with a literal.
- If a change needs site-specific values, they belong in a private config or wrapper script in a private repo, not here.

## Module conventions
- One public function per file: `Public/<Area>/<Verb-Noun>.ps1`. Helpers go in `Private/`.
- Add every new public function to `FunctionsToExport` in the `.psd1`. A test enforces this.
- Approved verbs only (`Get-Verb`). Singular nouns.
- `[CmdletBinding()]` everywhere. Anything that changes state uses `SupportsShouldProcess`, plus `ConfirmImpact = 'High'` when it's destructive.
- Output objects (`[pscustomobject]`), not formatted text. No `Write-Host` in module code; use `Write-Verbose` and `Write-Warning`.
- Comment-based help with `.SYNOPSIS`, `.DESCRIPTION`, `.PARAMETER` for anything non-obvious, and at least one `.EXAMPLE`. Tests enforce synopsis and examples.
- Use current platform APIs: CIM not WMI, the uninstall registry not `Win32_Product`, `pnputil /add-driver`, PowerShell 7.2+ syntax.
- Optional dependencies (ActiveDirectory, Hyper-V, UpdateServices) load lazily through `Assert-ModuleAvailable`, so the module still imports on machines without RSAT.
- Keep pure logic in private functions so it can be unit-tested without AD or Hyper-V (see `ConvertTo-WindowsRelease`, `Get-UninstallCommand`).

## Definition of done
1. `Invoke-ScriptAnalyzer -Path ./src -Recurse -Settings ./PSScriptAnalyzerSettings.psd1` returns nothing.
2. `Invoke-Pester ./tests` passes. Add unit tests for new pure logic.
3. `CHANGELOG.md` is updated under "Unreleased".
4. The diff contains no environment data (run `gitleaks detect` and eyeball it).
