[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$profilesPath = Join-Path $repoRoot 'patches\runtime-profiles.json'
$profiles = Get-Content -LiteralPath $profilesPath -Raw | ConvertFrom-Json
if ($profiles.SchemaVersion -ne 1) { throw 'Runtime profile schema is unsupported.' }

$expected = [ordered]@{
    Eota = [ordered]@{
        PatchRoot = 'patches/rogueessence'
        ProductExecutable = 'PMDO-EOTA.exe'
        Attestation = 'EOTA-runtime-attestation.json'
    }
}

$actualProfileNames = @($profiles.Profiles.PSObject.Properties.Name)
if ($actualProfileNames.Count -ne 1 -or $actualProfileNames[0] -cne 'Eota') {
    throw 'Runtime profile manifest must be Eota-only.'
}
foreach ($name in $expected.Keys) {
    $profile = $profiles.Profiles.$name
    if ($null -eq $profile) { throw "Missing runtime profile: $name" }
    foreach ($field in $expected[$name].Keys) {
        if ([string]$profile.$field -cne [string]$expected[$name][$field]) {
            throw "Runtime profile $name has an unexpected $field."
        }
    }
    $manifest = Join-Path $repoRoot (([string]$profile.PatchRoot).Replace('/', '\') + '\series.json')
    if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
        throw "Runtime profile $name has no patch manifest."
    }
}

$build = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Build-Upstream.ps1') -Raw
foreach ($marker in @('runtime-profiles.json', 'must contain only the Eota product',
    "patchSeries = 'Eota'", 'runtimeProfileManifestSha256',
    'Copy-Item -LiteralPath $executable -Destination $productPath')) {
    if ($build.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Build tooling is missing runtime-profile boundary marker: $marker"
    }
}
if ($build -match "(?i)Widescreen|(?<!\w)-Series\b") {
    throw 'Eota build tooling still exposes a removed product profile.'
}

$eotaPackager = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'New-ReleasePackages.ps1') -Raw
if ($eotaPackager.IndexOf('PMDO-EOTA.exe', [StringComparison]::Ordinal) -lt 0 -or
    $eotaPackager.IndexOf("patchSeries -cne 'Eota'", [StringComparison]::Ordinal) -lt 0) {
    throw 'Release packager is not bound to the Eota product profile.'
}

[pscustomobject]@{
    Profiles = @($expected.Keys).Count
    EotaExecutable = [string]$profiles.Profiles.Eota.ProductExecutable
    EotaOnly = $true
    Passed = $true
}
