[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$PatchRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) `
        'patches\rogueessence')
)

$ErrorActionPreference = 'Stop'

function Get-CanonicalPatchSha256([string]$Path) {
    $text = [IO.File]::ReadAllText($Path).Replace("`r`n", "`n").Replace("`r", "`n")
    $bytes = [Text.UTF8Encoding]::new($false).GetBytes($text)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '') }
    finally { $sha.Dispose() }
}

$expectedRoot = 'f7f79d1b2ebaf13633a4387cdb8deba73353a533'
$expectedDirect = @{
    'PMDC' = 'e975bd33e32bc774a43fdab24dc2e781c5a38bab'
    'DumpAsset' = '9d864d1425f002b051e7a54fffc639988d8ef9c9'
    'RawAsset' = '03c80dad937911572f8fb19903771a47956fc696'
}
$manifestPath = Join-Path $PatchRoot 'series.json'
if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw "RogueEssence patch manifest not found at '$manifestPath'."
}
$manifest = [IO.File]::ReadAllText($manifestPath) | ConvertFrom-Json
$patchSeries = @($manifest.Patches)
if ($manifest.SchemaVersion -ne 1 -or $patchSeries.Count -lt 1) {
    throw "RogueEssence patch manifest '$manifestPath' is invalid."
}
$approvedRecursiveOverrides = @{
    'PMDC/RogueEssence' = [string]$manifest.ExpectedHead
}

$expectedPatchFiles = @($patchSeries | ForEach-Object { [string]$_.File })
$actualPatchFiles = @(Get-ChildItem -LiteralPath $PatchRoot -File -Filter '*.patch' |
    Sort-Object Name | ForEach-Object { $_.Name })
if (($expectedPatchFiles -join "`n") -cne ($actualPatchFiles -join "`n")) {
    throw 'RogueEssence patch directory differs from its ordered manifest.'
}
foreach ($entry in $patchSeries) {
    $patchPath = Join-Path $PatchRoot ([string]$entry.File)
    $actualHash = Get-CanonicalPatchSha256 $patchPath
    if ($actualHash -cne [string]$entry.SHA256) {
        throw "RogueEssence patch hash mismatch for '$($entry.File)'."
    }
}

if (-not (Test-Path -LiteralPath (Join-Path $UpstreamRoot '.git'))) {
    throw "PMDODump checkout not found at '$UpstreamRoot'."
}

$actualRoot = (& git -C $UpstreamRoot rev-parse HEAD).Trim()
if ($actualRoot -ne $expectedRoot) {
    throw "PMDODump mismatch. Expected $expectedRoot, got $actualRoot."
}

foreach ($entry in $expectedDirect.GetEnumerator()) {
    $path = Join-Path $UpstreamRoot $entry.Key
    $actual = (& git -C $path rev-parse HEAD).Trim()
    if ($actual -ne $entry.Value) {
        throw "$($entry.Key) mismatch. Expected $($entry.Value), got $actual."
    }
}

$rogue = Join-Path $UpstreamRoot 'PMDC\RogueEssence'
$rogueStatus = @(& git -C $rogue status --porcelain --untracked-files=all `
    --ignore-submodules=all)
if ($LASTEXITCODE -ne 0 -or $rogueStatus.Count -gt 0) {
    throw "Patched RogueEssence worktree is not clean:`n$($rogueStatus -join [Environment]::NewLine)"
}
$rogueHead = (& git -C $rogue rev-parse HEAD).Trim()
$rogueTree = (& git -C $rogue show -s --format=%T HEAD).Trim()
if ($rogueHead -cne [string]$manifest.ExpectedHead -or
    $rogueTree -cne [string]$manifest.ExpectedTree) {
    throw "Patched RogueEssence identity mismatch. Expected head/tree '$($manifest.ExpectedHead)/$($manifest.ExpectedTree)', got '$rogueHead/$rogueTree'."
}
$rogueCommits = @(& git -C $rogue rev-list --reverse `
    "$($manifest.BaselineCommit)..HEAD")
$expectedRogueCommits = @($patchSeries | ForEach-Object { [string]$_.Commit })
if (($rogueCommits -join "`n") -cne ($expectedRogueCommits -join "`n")) {
    throw 'Patched RogueEssence commit chain differs from the locked patch series.'
}

$submoduleStatus = & git -C $UpstreamRoot submodule status --recursive
if ($LASTEXITCODE -ne 0) {
    throw 'Unable to read recursive submodule status.'
}

$notReady = @()
foreach ($line in $submoduleStatus) {
    if ($line -notmatch '^(?<status>[ +\-U])(?<sha>[0-9a-f]{40})\s+(?<path>\S+)') {
        $notReady += $line
        continue
    }

    $status = $Matches.status
    $sha = $Matches.sha
    $path = $Matches.path
    if ($status -eq ' ') {
        continue
    }

    if ($status -eq '+' -and $approvedRecursiveOverrides.ContainsKey($path) -and
        $approvedRecursiveOverrides[$path] -eq $sha) {
        continue
    }

    $notReady += $line
}
if ($notReady.Count -gt 0) {
    throw "Submodules are missing or differ from their gitlinks:`n$($notReady -join [Environment]::NewLine)"
}

[pscustomobject]@{
    PMDODump = $actualRoot
    DirectSubmodules = $expectedDirect.Count
    ApprovedRecursiveOverrides = $approvedRecursiveOverrides.Count
    RogueEssenceHead = $rogueHead
    RogueEssenceTree = $rogueTree
    RogueEssencePatches = $patchSeries.Count
    PatchSeries = 'Eota'
    RecursiveSubmoduleLines = @($submoduleStatus).Count
    Verified = $true
}

$submoduleStatus
