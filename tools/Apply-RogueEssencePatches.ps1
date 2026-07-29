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
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
$patches = [IO.Path]::GetFullPath($PatchRoot)
$rogue = Join-Path $upstream 'PMDC\RogueEssence'
$manifestPath = Join-Path $patches 'series.json'

function Invoke-RogueGit([string[]]$GitArgs) {
    $output = & git -c core.longpaths=true -C $rogue @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "git $($GitArgs -join ' ') failed in '$rogue'."
    }
    return $output
}

function Assert-CleanRogueEssence {
    $status = @(Invoke-RogueGit @(
        'status', '--porcelain', '--untracked-files=all', '--ignore-submodules=all'))
    if ($status.Count -gt 0) {
        throw "RogueEssence contains local changes; refusing to apply patches:`n$($status -join [Environment]::NewLine)"
    }
}

if (-not (Test-Path -LiteralPath (Join-Path $rogue '.git'))) {
    throw "RogueEssence checkout not found at '$rogue'."
}
if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw "RogueEssence patch manifest not found at '$manifestPath'."
}

$manifest = [IO.File]::ReadAllText($manifestPath) | ConvertFrom-Json
$patchEntries = @($manifest.Patches)
if ($manifest.SchemaVersion -ne 1 -or
    $manifest.BaselineCommit -notmatch '^[0-9a-f]{40}$' -or
    $manifest.ExpectedHead -notmatch '^[0-9a-f]{40}$' -or
    $manifest.ExpectedTree -notmatch '^[0-9a-f]{40}$' -or
    [string]::IsNullOrWhiteSpace($manifest.CommitterName) -or
    [string]::IsNullOrWhiteSpace($manifest.CommitterEmail) -or
    $patchEntries.Count -eq 0) {
    throw "RogueEssence patch manifest '$manifestPath' is invalid."
}

$expectedFiles = @($patchEntries | ForEach-Object { [string]$_.File })
$actualFiles = @(Get-ChildItem -LiteralPath $patches -File -Filter '*.patch' |
    Sort-Object Name | ForEach-Object { $_.Name })
if (($expectedFiles -join "`n") -cne ($actualFiles -join "`n")) {
    throw "RogueEssence patch files differ from the ordered manifest. Expected '$($expectedFiles -join ', ')'; found '$($actualFiles -join ', ')'."
}

$patchPaths = @()
foreach ($entry in $patchEntries) {
    if ($entry.Commit -notmatch '^[0-9a-f]{40}$' -or
        $entry.SHA256 -notmatch '^[0-9A-F]{64}$') {
        throw "Invalid RogueEssence patch entry '$($entry.File)'."
    }
    $path = Join-Path $patches ([string]$entry.File)
    $actualHash = Get-CanonicalPatchSha256 $path
    if ($actualHash -cne [string]$entry.SHA256) {
        throw "RogueEssence patch hash mismatch for '$($entry.File)'. Expected '$($entry.SHA256)', got '$actualHash'."
    }
    $patchPaths += $path
}

function Assert-PatchedResult {
    Assert-CleanRogueEssence
    $head = ([string](Invoke-RogueGit @('rev-parse', 'HEAD'))).Trim()
    $tree = ([string](Invoke-RogueGit @('show', '-s', '--format=%T', 'HEAD'))).Trim()
    if ($head -cne [string]$manifest.ExpectedHead) {
        throw "Patched RogueEssence head mismatch. Expected '$($manifest.ExpectedHead)', got '$head'."
    }
    if ($tree -cne [string]$manifest.ExpectedTree) {
        throw "Patched RogueEssence tree mismatch. Expected '$($manifest.ExpectedTree)', got '$tree'."
    }

    $range = "$($manifest.BaselineCommit)..HEAD"
    $actualCommits = @(Invoke-RogueGit @('rev-list', '--reverse', $range))
    $expectedCommits = @($patchEntries | ForEach-Object { [string]$_.Commit })
    if (($actualCommits -join "`n") -cne ($expectedCommits -join "`n")) {
        throw "Patched RogueEssence commit chain differs from the manifest. Expected '$($expectedCommits -join ', ')'; got '$($actualCommits -join ', ')'."
    }
}

Assert-CleanRogueEssence
$initialHead = ([string](Invoke-RogueGit @('rev-parse', 'HEAD'))).Trim()
if ($initialHead -ceq [string]$manifest.ExpectedHead) {
    Assert-PatchedResult
    [pscustomobject]@{
        Baseline = [string]$manifest.BaselineCommit
        Head = [string]$manifest.ExpectedHead
        Tree = [string]$manifest.ExpectedTree
        Patches = $patchEntries.Count
        AlreadyApplied = $true
    }
    return
}
if ($initialHead -cne [string]$manifest.BaselineCommit) {
    throw "RogueEssence must be at the official baseline or locked patched head. Expected '$($manifest.BaselineCommit)' or '$($manifest.ExpectedHead)', got '$initialHead'."
}

$oldName = $env:GIT_COMMITTER_NAME
$oldEmail = $env:GIT_COMMITTER_EMAIL
$oldDate = $env:GIT_COMMITTER_DATE
try {
    $env:GIT_COMMITTER_NAME = [string]$manifest.CommitterName
    $env:GIT_COMMITTER_EMAIL = [string]$manifest.CommitterEmail
    Remove-Item Env:GIT_COMMITTER_DATE -ErrorAction SilentlyContinue

    & git -c core.longpaths=true -c commit.gpgsign=false -C $rogue am `
        --committer-date-is-author-date @patchPaths
    if ($LASTEXITCODE -ne 0) {
        & git -C $rogue am --abort 2>$null
        throw "Unable to apply the locked RogueEssence patch series in '$rogue'."
    }
} finally {
    if ($null -eq $oldName) { Remove-Item Env:GIT_COMMITTER_NAME -ErrorAction SilentlyContinue }
    else { $env:GIT_COMMITTER_NAME = $oldName }
    if ($null -eq $oldEmail) { Remove-Item Env:GIT_COMMITTER_EMAIL -ErrorAction SilentlyContinue }
    else { $env:GIT_COMMITTER_EMAIL = $oldEmail }
    if ($null -eq $oldDate) { Remove-Item Env:GIT_COMMITTER_DATE -ErrorAction SilentlyContinue }
    else { $env:GIT_COMMITTER_DATE = $oldDate }
}

Assert-PatchedResult
[pscustomobject]@{
    Baseline = [string]$manifest.BaselineCommit
    Head = [string]$manifest.ExpectedHead
    Tree = [string]$manifest.ExpectedTree
    Patches = $patchEntries.Count
    AlreadyApplied = $false
}
