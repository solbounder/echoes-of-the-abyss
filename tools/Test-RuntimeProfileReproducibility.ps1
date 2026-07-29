[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$profilesPath = Join-Path $repoRoot 'patches\runtime-profiles.json'
$profiles = Get-Content -LiteralPath $profilesPath -Raw | ConvertFrom-Json
$profileHash = (Get-FileHash -LiteralPath $profilesPath -Algorithm SHA256).Hash
$checker = Join-Path $PSScriptRoot 'Test-RuntimeBuildReproducibility.ps1'
$temp = Join-Path ([IO.Path]::GetTempPath()) ('runtime-profile-repro-' + [guid]::NewGuid())

function New-Fixture([string]$Root) {
    $profile = $profiles.Profiles.Eota
    $manifestPath = Join-Path $repoRoot (([string]$profile.PatchRoot).Replace('/', '\') + '\series.json')
    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    New-Item -ItemType Directory -Path $Root -Force | Out-Null
    $executable = Join-Path $Root ([string]$profile.ProductExecutable)
    [IO.File]::WriteAllBytes($executable, [Text.Encoding]::UTF8.GetBytes('Eota reproducible fixture'))
    $attestation = [ordered]@{
        selfContained = $true
        sdkVersion = '8.0.422'
        dependencyArchiveLockSha256 = '7BD25D4272EBE7E63AA3A9230C833C7C8C4E5505DD441F4B29BB3F66F717416E'
        patchSeries = 'Eota'
        executable = [string]$profile.ProductExecutable
        executableSha256 = (Get-FileHash -LiteralPath $executable -Algorithm SHA256).Hash
        patchManifestSha256 = (Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash
        runtimeProfileManifestSha256 = $profileHash
        rogueEssenceHead = [string]$manifest.ExpectedHead
        rogueEssenceTree = [string]$manifest.ExpectedTree
        runtimePacks = @(
            @{ id = 'Microsoft.AspNetCore.App.Runtime.win-x64'; version = '8.0.28' }
            @{ id = 'Microsoft.NETCore.App.Runtime.win-x64'; version = '8.0.28' }
            @{ id = 'Microsoft.WindowsDesktop.App.Runtime.win-x64'; version = '8.0.28' }
        )
        packages = @()
    }
    [IO.File]::WriteAllText((Join-Path $Root ([string]$profile.Attestation)),
        ($attestation | ConvertTo-Json -Depth 6), [Text.UTF8Encoding]::new($false))
}

try {
    $a = Join-Path $temp 'Eota-a'
    $b = Join-Path $temp 'Eota-b'
    New-Fixture $a
    New-Fixture $b
    $result = & $checker -RuntimeA $a -RuntimeB $b

    [IO.File]::AppendAllText(
        (Join-Path $b ([string]$profiles.Profiles.Eota.Attestation)), 'tamper')
    $tamperRejected = $false
    try {
        & $checker -RuntimeA $a -RuntimeB $b | Out-Null
    } catch { $tamperRejected = $true }
    if (-not $tamperRejected) {
        throw 'Reproducibility checker accepted a modified attestation.'
    }

    [pscustomobject]@{
        Profiles = 1
        CleanRootsPerProfile = 2
        TamperedAttestationRejected = $true
        Passed = $true
    }
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
