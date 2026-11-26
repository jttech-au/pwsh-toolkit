#Requires -Version 7.2
# StrictMode is intentionally not enabled module-wide: registry/AD/CIM objects routinely
# omit optional properties, and strict property access would turn those into errors.

$private = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private') -Filter *.ps1 -File -ErrorAction SilentlyContinue)
$public  = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public')  -Filter *.ps1 -File -Recurse -ErrorAction SilentlyContinue)

foreach ($file in @($private + $public)) {
    try {
        . $file.FullName
    }
    catch {
        throw "Failed to load $($file.FullName): $($_.Exception.Message)"
    }
}

# Exports are declared explicitly in the manifest (FunctionsToExport) for fast discovery.
Export-ModuleMember -Function $public.BaseName
