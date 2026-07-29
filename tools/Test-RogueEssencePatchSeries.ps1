[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$PatchRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) `
        'patches\rogueessence'),
    [string]$TempRoot = 'C:\src\pmd-eota\artifacts\patch-series-smoke'
)

$ErrorActionPreference = 'Stop'
$source = [IO.Path]::GetFullPath((Join-Path $UpstreamRoot 'PMDC\RogueEssence'))
$temp = [IO.Path]::GetFullPath($TempRoot)
$testRoot = [IO.Path]::GetFullPath((Join-Path $temp ([Guid]::NewGuid().ToString('N'))))
$safePrefix = $temp.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
if (-not $testRoot.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to create or remove patch smoke data outside '$temp'."
}
if (-not (Test-Path -LiteralPath (Join-Path $source '.git'))) {
    throw "RogueEssence source checkout not found at '$source'."
}

$manifest = [IO.File]::ReadAllText((Join-Path $PatchRoot 'series.json')) |
    ConvertFrom-Json
$fakeUpstream = $testRoot
$fakePmdc = Join-Path $fakeUpstream 'PMDC'
$clone = Join-Path $fakePmdc 'RogueEssence'
$apply = Join-Path $PSScriptRoot 'Apply-RogueEssencePatches.ps1'

try {
    New-Item -ItemType Directory -Force -Path $fakePmdc | Out-Null
    & git -c core.longpaths=true clone --no-hardlinks --no-checkout $source $clone
    if ($LASTEXITCODE -ne 0) { throw 'Unable to create isolated RogueEssence clone.' }
    & git -c core.longpaths=true -c advice.detachedHead=false -C $clone `
        checkout --quiet --detach `
        ([string]$manifest.BaselineCommit)
    if ($LASTEXITCODE -ne 0) { throw 'Unable to check out the locked RogueEssence baseline.' }

    $first = & $apply -UpstreamRoot $fakeUpstream -PatchRoot $PatchRoot
    if ($first.AlreadyApplied -ne $false -or
        $first.Head -cne [string]$manifest.ExpectedHead -or
        $first.Tree -cne [string]$manifest.ExpectedTree) {
        throw 'First portable RogueEssence patch application returned the wrong identity.'
    }

    $second = & $apply -UpstreamRoot $fakeUpstream -PatchRoot $PatchRoot
    if ($second.AlreadyApplied -ne $true -or
        $second.Head -cne [string]$manifest.ExpectedHead) {
        throw 'Repeated RogueEssence patch application is not idempotent.'
    }

    $dirtyPath = Join-Path $clone 'eota-patch-smoke-untracked.cs'
    [IO.File]::WriteAllText($dirtyPath, 'dirty worktree must be rejected')
    $dirtyRejected = $false
    try {
        & $apply -UpstreamRoot $fakeUpstream -PatchRoot $PatchRoot | Out-Null
    } catch {
        $dirtyRejected = $_.Exception.Message.IndexOf(
            'contains local changes', [StringComparison]::OrdinalIgnoreCase) -ge 0
    } finally {
        Remove-Item -LiteralPath $dirtyPath -Force -ErrorAction SilentlyContinue
    }
    if (-not $dirtyRejected) {
        throw 'Portable RogueEssence patch helper did not reject a dirty worktree.'
    }

    [pscustomobject]@{
        Baseline = [string]$manifest.BaselineCommit
        Head = [string]$manifest.ExpectedHead
        Tree = [string]$manifest.ExpectedTree
        Patches = @($manifest.Patches).Count
        PatchSeries = 'Eota'
        FirstApplication = 'verified'
        RepeatedApplication = 'idempotent'
        DirtyWorktree = 'rejected'
        Passed = $true
    }
} finally {
    if (Test-Path -LiteralPath $testRoot) {
        $resolved = [IO.Path]::GetFullPath($testRoot)
        if (-not $resolved.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove unexpected patch smoke path '$resolved'."
        }
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
