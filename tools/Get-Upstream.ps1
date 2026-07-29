[CmdletBinding()]
param(
    [string]$Destination = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$PatchRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) `
        'patches\rogueessence')
)

$ErrorActionPreference = 'Stop'
$expected = 'f7f79d1b2ebaf13633a4387cdb8deba73353a533'
$parent = Split-Path -Parent $Destination
$manifestPath = Join-Path $PatchRoot 'series.json'
if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw "RogueEssence patch manifest not found at '$manifestPath'."
}
$manifest = [IO.File]::ReadAllText($manifestPath) | ConvertFrom-Json

function Assert-CleanRepository([string]$Path, [string]$Label) {
    $status = @(& git -C $Path status --porcelain --untracked-files=all `
        --ignore-submodules=all)
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to inspect $Label at '$Path'."
    }
    if ($status.Count -gt 0) {
        throw "$Label contains local changes; refusing a forced submodule checkout:`n$($status -join [Environment]::NewLine)"
    }
}

function Assert-SafeExistingCheckout([string]$Root) {
    Assert-CleanRepository $Root 'PMDODump'
    $submoduleStatus = @(& git -C $Root submodule status --recursive)
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to inspect recursive submodules under '$Root'."
    }
    foreach ($line in $submoduleStatus) {
        if ($line -notmatch '^(?<status>[ +\-U])(?<sha>[0-9a-f]{40})\s+(?<path>\S+)') {
            throw "Unrecognized recursive submodule status: '$line'."
        }
        $state = $Matches.status
        $sha = $Matches.sha
        $relative = $Matches.path
        if ($state -eq 'U') {
            throw "Recursive submodule '$relative' has unresolved changes."
        }
        if ($state -eq '+' -and
            -not ($relative -ceq 'PMDC/RogueEssence' -and
                $sha -ceq [string]$manifest.ExpectedHead)) {
            throw "Recursive submodule '$relative' is at unapproved commit '$sha'."
        }

        $repo = Join-Path $Root ($relative -replace '/', '\')
        if ($state -ne '-' -and
            (Test-Path -LiteralPath (Join-Path $repo '.git'))) {
            Assert-CleanRepository $repo "recursive submodule '$relative'"
        }
    }
}

if (Test-Path -LiteralPath $Destination) {
    if (-not (Test-Path -LiteralPath (Join-Path $Destination '.git'))) {
        throw "Destination exists and is not a Git checkout: '$Destination'."
    }

    $actual = (& git -C $Destination rev-parse HEAD).Trim()
    if ($actual -ne $expected) {
        throw "Existing checkout is not the supported pin. Expected $expected, got $actual."
    }
    Assert-SafeExistingCheckout $Destination
} else {
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
    & git -c core.longpaths=true clone --branch v0.8.12 --recurse-submodules `
        https://github.com/audinowho/PMDODump.git $Destination
    if ($LASTEXITCODE -ne 0) { throw 'PMDODump clone failed.' }
}

& git -c core.longpaths=true -C $Destination submodule update --init --recursive --force
if ($LASTEXITCODE -ne 0) { throw 'Pinned recursive submodule checkout failed.' }

& (Join-Path $PSScriptRoot 'Apply-RogueEssencePatches.ps1') `
    -UpstreamRoot $Destination -PatchRoot $PatchRoot
& (Join-Path $PSScriptRoot 'Verify-Upstream.ps1') `
    -UpstreamRoot $Destination -PatchRoot $PatchRoot
