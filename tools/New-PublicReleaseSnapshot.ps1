[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$SourceRef,
    [Parameter(Mandatory)]
    [string]$OutputDirectory,
    [string]$ReleaseDirectory,
    [switch]$RequireTag = $true
)

$ErrorActionPreference = 'Stop'
if ($RequireTag -and [string]::IsNullOrWhiteSpace($ReleaseDirectory)) {
    throw 'ReleaseDirectory is mandatory for a tagged public release snapshot.'
}
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$repoRoot = Split-Path -Parent $PSScriptRoot
$output = [IO.Path]::GetFullPath($OutputDirectory)
$commit = (& git -C $repoRoot rev-parse "$SourceRef`^{commit}").Trim()
if ($LASTEXITCODE -ne 0 -or $commit -notmatch '^[0-9a-f]{40}$') { throw "Source ref is not a commit: $SourceRef" }
if ($RequireTag) {
    $tagCommit = (& git -C $repoRoot rev-list -n 1 $SourceRef 2>$null).Trim()
    $knownTags = @(& git -C $repoRoot tag --points-at $commit)
    if ($LASTEXITCODE -ne 0 -or $tagCommit -cne $commit -or $knownTags -notcontains $SourceRef) {
        throw "Public snapshots must be generated from an exact local release tag: $SourceRef"
    }
}
if (Test-Path -LiteralPath $output) {
    if (@(Get-ChildItem -LiteralPath $output -Force).Count -gt 0) { throw "Public snapshot output must be empty: $output" }
} else { New-Item -ItemType Directory -Path $output | Out-Null }

$temp = Join-Path ([IO.Path]::GetTempPath()) ("eota-public-snapshot-" + [guid]::NewGuid())
try {
    New-Item -ItemType Directory -Path $temp | Out-Null
    $archive = Join-Path $temp 'source.zip'; $extract = Join-Path $temp 'source'
    $paths = @(
        '.gitattributes', 'LICENSE.md', 'public-snapshot', 'quest/Echoes_of_the_Abyss', 'patches/rogueessence', 'licenses/nuget-url-only',
        'docs/upstream-lock.md', 'docs/engine-save-hardening.md', 'docs/quest-architecture.md', 'docs/build-audit.md',
        'tools/Get-Upstream.ps1', 'tools/Apply-RogueEssencePatches.ps1', 'tools/Verify-Upstream.ps1',
        'tools/Install-DotNetSdk.ps1', 'tools/Build-Upstream.ps1', 'tools/Test-RogueEssencePatchSeries.ps1'
    )
    & git -C $repoRoot archive --format=zip --output=$archive $commit -- @paths
    if ($LASTEXITCODE -ne 0) { throw 'Unable to archive the public allowlist from the source commit.' }
    [IO.Compression.ZipFile]::ExtractToDirectory($archive, $extract)

    foreach ($item in @(Get-ChildItem -LiteralPath (Join-Path $extract 'public-snapshot') -Force)) {
        Copy-Item -LiteralPath $item.FullName -Destination $output -Recurse
    }
    Copy-Item -LiteralPath (Join-Path $extract 'LICENSE.md') -Destination (Join-Path $output 'LICENSE.md')
    Copy-Item -LiteralPath (Join-Path $extract '.gitattributes') -Destination (Join-Path $output '.gitattributes')
    foreach ($directory in @('quest', 'docs', 'tools', 'licenses')) {
        Copy-Item -LiteralPath (Join-Path $extract $directory) -Destination (Join-Path $output $directory) -Recurse
    }
    Copy-Item -LiteralPath (Join-Path $extract 'patches') -Destination (Join-Path $output 'patches') -Recurse

    [xml]$mod = Get-Content -LiteralPath (Join-Path $output 'quest\Echoes_of_the_Abyss\Mod.xml') -Raw
    $version = [string]$mod.Header.Version
    if ([string]$mod.Header.Author -cne 'solbounder') {
        throw 'Public snapshots require the pseudonymous release author.'
    }
    $publicTag = "v$version"
    $questTree = (& git -C $repoRoot rev-parse "$commit`:quest/Echoes_of_the_Abyss").Trim()
    if ($RequireTag -and $SourceRef -cne $publicTag) { throw "Release tag must match Mod.xml version: $publicTag" }

    $packages = @()
    if (-not [string]::IsNullOrWhiteSpace($ReleaseDirectory)) {
        $releaseRoot = [IO.Path]::GetFullPath($ReleaseDirectory)
        $sumsPath = Join-Path $releaseRoot 'SHA256SUMS.txt'
        if (-not (Test-Path -LiteralPath $sumsPath -PathType Leaf)) { throw "Release checksums are missing: $sumsPath" }
        $checksumRecords = @{}
        foreach ($line in @(Get-Content -LiteralPath $sumsPath)) {
            if ($line -notmatch '^(?<hash>[0-9a-f]{64})  (?<name>[^\\/]+)$') { throw "Invalid release checksum line: $line" }
            if ($checksumRecords.ContainsKey($Matches.name)) { throw "Duplicate release checksum entry: $($Matches.name)" }
            $checksumRecords[$Matches.name] = $Matches.hash.ToUpperInvariant()
            $packages += [ordered]@{ name = $Matches.name; sha256 = $Matches.hash.ToUpperInvariant() }
        }
        $questName = "Echoes-of-the-Abyss-$version-quest-source.zip"
        $overlayName = "Echoes-of-the-Abyss-$version-PMDO-0.8.12-windows-x64.zip"
        $expectedNames = @($overlayName, $questName)
        if ($checksumRecords.Count -ne 2 -or @($expectedNames | Where-Object { -not $checksumRecords.ContainsKey($_) }).Count -gt 0) {
            throw 'Release checksums do not name the exact expected two packages.'
        }
        foreach ($name in $expectedNames) {
            $packagePath = Join-Path $releaseRoot $name
            if (-not (Test-Path -LiteralPath $packagePath -PathType Leaf) -or
                (Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash -cne $checksumRecords[$name]) {
                throw "Release package is missing or does not match SHA256SUMS.txt: $name"
            }
        }
        $overlayArchive = [IO.Compression.ZipFile]::OpenRead((Join-Path $releaseRoot $overlayName))
        try {
            $manifestEntry = $overlayArchive.GetEntry('release-manifest.json')
            if ($null -eq $manifestEntry) { throw 'Overlay package has no release-manifest.json.' }
            $reader = [IO.StreamReader]::new($manifestEntry.Open(), [Text.Encoding]::UTF8)
            try { $releaseManifest = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
        } finally { $overlayArchive.Dispose() }
        if ($releaseManifest.format -ne 2 -or $releaseManifest.sourceCommit -cne $commit -or
            $releaseManifest.questTree -cne $questTree -or $releaseManifest.publicTag -cne $publicTag -or
            $releaseManifest.questPackage -cne $questName -or
            $releaseManifest.questPackageSha256 -cne $checksumRecords[$questName]) {
            throw 'Release package provenance does not match the public source snapshot.'
        }
        Copy-Item -LiteralPath $sumsPath -Destination (Join-Path $output 'SHA256SUMS.txt')
    }
    $patchManifest = Get-Content -LiteralPath (Join-Path $output 'patches\rogueessence\series.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $snapshot = [ordered]@{
        format = 1
        publicTag = $publicTag
        privateSourceCommit = $commit
        questTree = $questTree
        runtimePatchHead = [string]$patchManifest.ExpectedHead
        runtimePatchTree = [string]$patchManifest.ExpectedTree
        packages = $packages
    } | ConvertTo-Json -Depth 5
    [IO.File]::WriteAllText((Join-Path $output 'SOURCE_SNAPSHOT.json'), ($snapshot + "`n"), [Text.UTF8Encoding]::new($false))

    $forbidden = @()
    foreach ($file in @(Get-ChildItem -LiteralPath $output -Recurse -File)) {
        if ($file.Extension -match '(?i)^\.(exe|dll|pdb|zip|dmp|rssv|rsqs|rgrs)$') { $forbidden += $file.FullName; continue }
        if ($file.Length -lt 5MB) {
            $text = Get-Content -LiteralPath $file.FullName -Raw -ErrorAction SilentlyContinue
            if ($text -match '(?i)gmail\.com|C:\\Users\\|github_pat_|ghp_[A-Za-z0-9]') { $forbidden += $file.FullName }
        }
    }
    if ($forbidden.Count -gt 0) { throw "Public snapshot privacy/allowlist check failed:`n$($forbidden -join [Environment]::NewLine)" }

    [pscustomobject]@{ Result = 'Pass'; SourceRef = $SourceRef; SourceCommit = $commit; Output = $output; Files = @(Get-ChildItem -LiteralPath $output -Recurse -File).Count }
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
