[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$SourceRef,
    [Parameter(Mandatory)]
    [string]$OutputDirectory,
    [string]$ReleaseDirectory,
    [switch]$RequireTag = $true,
    [switch]$UseWorkingTree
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
if ($RequireTag -and $UseWorkingTree) {
    throw 'A tagged public release snapshot cannot use an uncommitted worktree.'
}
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
        '.gitattributes', 'LICENSE.md', 'public-snapshot', 'quest/Echoes_of_the_Abyss', 'sidebar',
        'patches/rogueessence', 'patches/runtime-profiles.json', 'licenses/nuget-url-only',
        'docs/upstream-lock.md', 'docs/engine-save-hardening.md', 'docs/quest-architecture.md', 'docs/build-audit.md',
        'docs/xatu-resonance-gacha.md',
        'tools/Get-Upstream.ps1', 'tools/Apply-RogueEssencePatches.ps1', 'tools/Verify-Upstream.ps1',
        'tools/Install-DotNetSdk.ps1', 'tools/Build-Upstream.ps1', 'tools/Test-RogueEssencePatchSeries.ps1',
        'tools/Test-WidescreenSidebar.ps1', 'tools/Test-XatuGachaEnginePatch.ps1', 'tools/Test-XatuGachaRuntime.ps1',
        'tools/Test-RecruitmentMigrationV11.ps1', 'tools/Test-RecruitmentStatic.ps1',
        'tools/Test-RuntimeProfiles.ps1', 'tools/Test-RuntimeBuildReproducibility.ps1',
        'tools/New-AwakeningData.ps1', 'tools/New-AwakeningSprites.ps1',
        'tools/Test-AwakeningLogic.ps1', 'tools/Test-AwakeningStatic.ps1',
        'tools/Test-AwakeningSprites.ps1', 'tools/Test-AwakeningRuntime.ps1',
        'assets/source/spritecollab/awakening-forms.json',
        'tests/Eota.SidebarLayoutSmoke', 'tests/Eota.LogicHarness',
        'tests/awakening_harness.lua', 'tests/recruitment_migration_v11_harness.lua'
    )
    if ($UseWorkingTree) {
        New-Item -ItemType Directory -Path $extract | Out-Null
        $worktreeFiles = @(& git -c core.quotepath=false -C $repoRoot ls-files --cached --others --exclude-standard -- @paths)
        if ($LASTEXITCODE -ne 0 -or $worktreeFiles.Count -eq 0) {
            throw 'Unable to enumerate the public allowlist from the worktree.'
        }
        foreach ($relative in $worktreeFiles) {
            $source = Join-Path $repoRoot $relative.Replace('/', '\')
            if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { continue }
            $destination = Join-Path $extract $relative.Replace('/', '\')
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
            Copy-Item -LiteralPath $source -Destination $destination
        }
    } else {
        & git -C $repoRoot archive --format=zip --output=$archive $commit -- @paths
        if ($LASTEXITCODE -ne 0) { throw 'Unable to archive the public allowlist from the source commit.' }
        [IO.Compression.ZipFile]::ExtractToDirectory($archive, $extract)
    }

    foreach ($item in @(Get-ChildItem -LiteralPath (Join-Path $extract 'public-snapshot') -Force)) {
        Copy-Item -LiteralPath $item.FullName -Destination $output -Recurse
    }
    Copy-Item -LiteralPath (Join-Path $extract 'LICENSE.md') -Destination (Join-Path $output 'LICENSE.md')
    Copy-Item -LiteralPath (Join-Path $extract '.gitattributes') -Destination (Join-Path $output '.gitattributes')
    foreach ($directory in @('quest', 'sidebar', 'docs', 'tools', 'tests', 'licenses', 'assets')) {
        Copy-Item -LiteralPath (Join-Path $extract $directory) -Destination (Join-Path $output $directory) -Recurse
    }
    Copy-Item -LiteralPath (Join-Path $extract 'patches') -Destination (Join-Path $output 'patches') -Recurse

    [xml]$mod = Get-Content -LiteralPath (Join-Path $output 'quest\Echoes_of_the_Abyss\Mod.xml') -Raw
    $version = [string]$mod.Header.Version
    if ([string]$mod.Header.Author -cne 'solbounder') {
        throw 'Public snapshots require the pseudonymous release author.'
    }
    $publicTag = "v$version"
    if ($UseWorkingTree) {
        $questSource = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'
        $digestLines = foreach ($file in @(Get-ChildItem -LiteralPath $questSource -Recurse -File |
                Sort-Object { $_.FullName.Substring($questSource.Length + 1).Replace('\', '/') } -CaseSensitive)) {
            $relative = $file.FullName.Substring($questSource.Length + 1).Replace('\', '/')
            "$relative`t$((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash)"
        }
        $digestBytes = [Text.UTF8Encoding]::new($false).GetBytes(($digestLines -join "`n"))
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            $questTree = 'worktree-sha256:' +
                [BitConverter]::ToString($sha.ComputeHash($digestBytes)).Replace('-', '').ToLowerInvariant()
        } finally { $sha.Dispose() }
    } else {
        $questTree = (& git -C $repoRoot rev-parse "$commit`:quest/Echoes_of_the_Abyss").Trim()
    }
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
        $questName = "Echoes-of-the-Abyss-Android-Quest-Update-v$version.zip"
        $thorName = "Echoes-of-the-Abyss-Android-Thor-Update-v$version.zip"
        $expectedNames = @($questName, $thorName)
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
        $questArchive = [IO.Compression.ZipFile]::OpenRead((Join-Path $releaseRoot $questName))
        try {
            $modEntry = $questArchive.GetEntry('Echoes_of_the_Abyss/Mod.xml')
            if ($null -eq $modEntry) { throw 'Android Quest package has no Mod.xml.' }
            $reader = [IO.StreamReader]::new($modEntry.Open(), [Text.Encoding]::UTF8)
            try { [xml]$packageMod = $reader.ReadToEnd() } finally { $reader.Dispose() }
        } finally { $questArchive.Dispose() }
        if ([string]$packageMod.Header.Version -cne $version -or
            [string]$packageMod.Header.Author -cne 'solbounder') {
            throw 'Android Quest package identity does not match the public source snapshot.'
        }
        $thorArchive = [IO.Compression.ZipFile]::OpenRead((Join-Path $releaseRoot $thorName))
        try {
            if ($null -eq $thorArchive.GetEntry('PMDO-Android-Player-v0.1.11.apk') -or
                $null -eq $thorArchive.GetEntry('ANDROID-THOR-RELEASE.txt')) {
                throw 'Android Thor package is missing its final player APK or release instructions.'
            }
        } finally { $thorArchive.Dispose() }
        Copy-Item -LiteralPath $sumsPath -Destination (Join-Path $output 'SHA256SUMS.txt')
    }
    $patchManifest = Get-Content -LiteralPath (Join-Path $output 'patches\rogueessence\series.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $snapshot = [ordered]@{
        format = 2
        publicTag = $publicTag
        privateSourceCommit = $commit
        sourceState = $(if ($UseWorkingTree) { 'uncommitted-worktree' } else { 'commit' })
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
