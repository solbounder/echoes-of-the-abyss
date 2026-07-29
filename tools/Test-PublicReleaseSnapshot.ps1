[CmdletBinding()]
param(
    [string]$SourceRef = (& git -C (Split-Path -Parent $PSScriptRoot) rev-parse HEAD).Trim(),
    [string]$ReleaseDirectory,
    [string]$RuntimeExecutable = 'C:\src\pmd-eota\runtime\win-x64\PMDO-EOTA.exe',
    [string]$RuntimeAttestation = (Join-Path (Split-Path -Parent $RuntimeExecutable) 'EOTA-runtime-attestation.json'),
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$temp = Join-Path ([IO.Path]::GetTempPath()) ("eota-public-test-" + [guid]::NewGuid())
try {
    New-Item -ItemType Directory -Path $temp | Out-Null
    $commit = (& git -C $repoRoot rev-parse "$SourceRef`^{commit}").Trim()
    $missingReleaseRejected = $false
    try {
        & (Join-Path $PSScriptRoot 'New-PublicReleaseSnapshot.ps1') -SourceRef $commit -OutputDirectory (Join-Path $temp 'must-reject') -RequireTag:$true | Out-Null
    } catch { $missingReleaseRejected = $_.Exception.Message -match 'ReleaseDirectory is mandatory' }
    if (-not $missingReleaseRejected) { throw 'Tagged public snapshot accepted a missing ReleaseDirectory.' }
    $snapshotRoot = Join-Path $temp 'snapshot'
    $effectiveReleaseDirectory = $ReleaseDirectory
    if ([string]::IsNullOrWhiteSpace($effectiveReleaseDirectory)) {
        $effectiveReleaseDirectory = Join-Path $temp 'release'
        & (Join-Path $PSScriptRoot 'New-ReleasePackages.ps1') -RuntimeExecutable $RuntimeExecutable `
            -RuntimeAttestation $RuntimeAttestation -UpstreamRoot $UpstreamRoot -SourceCommit $commit `
            -OutputDirectory $effectiveReleaseDirectory | Out-Null
    }
    & (Join-Path $PSScriptRoot 'New-PublicReleaseSnapshot.ps1') -SourceRef $SourceRef -OutputDirectory $snapshotRoot -ReleaseDirectory $effectiveReleaseDirectory -RequireTag:$false | Out-Null
    foreach ($required in @(
        '.gitattributes', 'README.md', 'LICENSE.md', 'THIRD_PARTY.md', 'CHANGELOG.md', 'SOURCE_SNAPSHOT.json',
        '.github\ISSUE_TEMPLATE\bug-report.yml', '.github\ISSUE_TEMPLATE\playtest-feedback.yml',
        'quest\Echoes_of_the_Abyss\Mod.xml', 'sidebar\README.md',
        'patches\rogueessence\series.json',
        'patches\runtime-profiles.json',
        'licenses\nuget-url-only\manifest.json',
        'tools\Get-Upstream.ps1', 'tools\New-AwakeningSprites.ps1',
        'tools\Test-AwakeningRuntime.ps1',
        'assets\source\spritecollab\awakening-forms.json',
        'tests\Eota.SidebarLayoutSmoke\Program.cs', 'docs\upstream-lock.md')) {
        if (-not (Test-Path -LiteralPath (Join-Path $snapshotRoot $required))) { throw "Public snapshot is missing: $required" }
    }
    $snapshotProfiles = Get-Content -LiteralPath (Join-Path $snapshotRoot 'patches\runtime-profiles.json') -Raw | ConvertFrom-Json
    $profileNames = @($snapshotProfiles.Profiles.PSObject.Properties.Name)
    if ($profileNames.Count -ne 1 -or $profileNames[0] -cne 'Eota') {
        throw 'Public source snapshot runtime profile is not Eota-only.'
    }
    foreach ($profileName in @('Eota')) {
        $profile = $snapshotProfiles.Profiles.$profileName
        if ($null -eq $profile) { throw "Public source snapshot is missing runtime profile: $profileName" }
        $profileManifest = Join-Path $snapshotRoot (([string]$profile.PatchRoot).Replace('/', '\') + '\series.json')
        if (-not (Test-Path -LiteralPath $profileManifest -PathType Leaf)) {
            throw "Public source snapshot cannot resolve runtime profile: $profileName"
        }
    }
    $readme = Get-Content -LiteralPath (Join-Path $snapshotRoot 'README.md') -Raw
    foreach ($marker in @('PMDO', '0.8.12', 'Android-Quest-Update-v0.8.6.zip', 'PMDO Android Player', 'does not replace', 'nicht ersetzt')) {
        if ($readme -notmatch [regex]::Escape($marker)) { throw "Public player README marker is missing: $marker" }
    }
    $snapshot = Get-Content -LiteralPath (Join-Path $snapshotRoot 'SOURCE_SNAPSHOT.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $snapshotPatchManifest = Get-Content -LiteralPath (Join-Path $snapshotRoot 'patches\rogueessence\series.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($snapshot.privateSourceCommit -cne $commit -or
        $snapshot.runtimePatchHead -cne [string]$snapshotPatchManifest.ExpectedHead) {
        throw 'Public source provenance is wrong.'
    }
    [xml]$mod = Get-Content -LiteralPath (Join-Path $snapshotRoot 'quest\Echoes_of_the_Abyss\Mod.xml') -Raw
    if ($snapshot.publicTag -cne "v$([string]$mod.Header.Version)" -or @($snapshot.packages).Count -ne 2) { throw 'Public release identity is incomplete.' }
    foreach ($package in @($snapshot.packages)) {
        $path = Join-Path $effectiveReleaseDirectory ([string]$package.name)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -cne [string]$package.sha256) {
            throw "Public snapshot package binding is wrong: $($package.name)"
        }
    }
    & (Join-Path $snapshotRoot 'tools\Test-RogueEssencePatchSeries.ps1') -PatchRoot (Join-Path $snapshotRoot 'patches\rogueessence') | Out-Null

    $sourceLines = @(& git -c core.quotepath=false -C $repoRoot ls-tree -r $commit -- quest/Echoes_of_the_Abyss)
    foreach ($line in $sourceLines) {
        if ($line -notmatch '^100644 blob (?<blob>[0-9a-f]{40})\tquest/Echoes_of_the_Abyss/(?<path>.+)$') { throw "Unexpected Quest tree entry: $line" }
        $publicFile = Join-Path (Join-Path $snapshotRoot 'quest\Echoes_of_the_Abyss') $Matches.path.Replace('/', '\')
        if (-not (Test-Path -LiteralPath $publicFile) -or (& git hash-object $publicFile).Trim() -cne $Matches.blob) { throw "Public Quest source differs from tagged blob: $($Matches.path)" }
    }
    if (@(Get-ChildItem -LiteralPath $snapshotRoot -Recurse -File | Where-Object { $_.Extension -match '(?i)^\.(exe|dll|pdb|zip)$' }).Count -gt 0) { throw 'Public source snapshot contains a binary/archive.' }
    if (-not (Test-Path -LiteralPath (Join-Path $snapshotRoot 'SHA256SUMS.txt'))) { throw 'Public snapshot omitted release checksums.' }
    [pscustomobject]@{ Result = 'Pass'; SourceCommit = $commit; QuestFiles = $sourceLines.Count; PublicFiles = @(Get-ChildItem -LiteralPath $snapshotRoot -Recurse -File).Count }
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
