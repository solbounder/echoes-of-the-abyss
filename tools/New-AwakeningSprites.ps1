[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64-eota-v6-full-20260720',
    [string]$QuestRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss'),
    [string]$SpriteCollabRoot
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $repoRoot 'assets\source\spritecollab\awakening-forms.json'
$manifest = [IO.File]::ReadAllText($manifestPath, [Text.Encoding]::UTF8) |
    ConvertFrom-Json
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) (
    'eota-awakening-sprites-' + [Guid]::NewGuid().ToString('N'))

function Invoke-Git([string[]]$Arguments, [string]$Failure) {
    $output = @(& git @Arguments 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "$Failure`n$($output -join [Environment]::NewLine)"
    }
    return $output
}

function Assert-Commit([string]$Root, [string]$Expected, [string]$Label) {
    $commitOutput = @(Invoke-Git @('-C', $Root, 'rev-parse', 'HEAD') `
        "Unable to read $Label commit.")
    $actual = $commitOutput[-1].ToString().Trim()
    if ($actual -cne $Expected) {
        throw "$Label must be pinned to $Expected; found $actual."
    }
}

function Remove-VerifiedTemp([string]$Path) {
    $full = [IO.Path]::GetFullPath($Path).TrimEnd('\', '/')
    $prefix = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/') +
        [IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -or
        -not (Split-Path -Leaf $full).StartsWith(
            'eota-awakening-sprites-', [StringComparison]::Ordinal)) {
        throw "Refusing to remove unverified sprite-import temp root '$full'."
    }
    if (Test-Path -LiteralPath $full) {
        Remove-Item -LiteralPath $full -Recurse -Force
    }
}

New-Item -ItemType Directory -Path $tempRoot | Out-Null
try {
    $spriteRepo = $SpriteCollabRoot
    if ([string]::IsNullOrWhiteSpace($spriteRepo)) {
        $spriteRepo = Join-Path $tempRoot 'SpriteCollab'
        Invoke-Git @('init', $spriteRepo) 'Unable to initialize SpriteCollab cache.' |
            Out-Null
        Invoke-Git @('-C', $spriteRepo, 'remote', 'add', 'origin',
            [string]$manifest.repository) 'Unable to configure SpriteCollab remote.' |
            Out-Null
        Invoke-Git @('-C', $spriteRepo, 'fetch', '--depth=1', 'origin',
            [string]$manifest.commit) 'Unable to fetch the pinned SpriteCollab commit.' |
            Out-Null
        Invoke-Git @('-C', $spriteRepo, 'checkout', '--detach',
            [string]$manifest.commit) 'Unable to check out the pinned SpriteCollab commit.' |
            Out-Null
    }
    $spriteRepo = [IO.Path]::GetFullPath($spriteRepo)
    Assert-Commit $spriteRepo ([string]$manifest.commit) 'SpriteCollab'
    Assert-Commit (Join-Path $UpstreamRoot 'RawAsset') `
        ([string]$manifest.pmdoRawAssetCommit) 'PMDO RawAsset'

    $archive = Join-Path $tempRoot 'spritecollab.tar'
    $paths = @([string]$manifest.licensePath)
    foreach ($form in @($manifest.forms)) {
        $paths += 'sprite/' + [string]$form.dex + '/0001'
    }
    Invoke-Git (@('-C', $spriteRepo, 'archive', '--format=tar',
        "--output=$archive", [string]$manifest.commit, '--') + $paths) `
        'Unable to archive the pinned Awakening sprite sources.' | Out-Null
    $sourceRoot = Join-Path $tempRoot 'source'
    New-Item -ItemType Directory -Path $sourceRoot | Out-Null
    $tarOutput = @(& tar -xf $archive -C $sourceRoot 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to extract pinned SpriteCollab sources.`n$($tarOutput -join [Environment]::NewLine)"
    }

    $rawRoot = Join-Path $tempRoot 'RawAsset'
    $assetRoot = Join-Path $tempRoot 'Asset'
    $appRoot = Join-Path $tempRoot 'AppData'
    foreach ($directory in @(
            (Join-Path $rawRoot 'Sprite'),
            (Join-Path $assetRoot 'Content\Chara'),
            $appRoot)) {
        New-Item -ItemType Directory -Force -Path $directory | Out-Null
    }
    foreach ($assetDirectory in @('Base', 'Controls', 'Strings', 'Editor')) {
        Copy-Item -LiteralPath (Join-Path $RuntimeRoot $assetDirectory) `
            -Destination $assetRoot -Recurse
    }
    Copy-Item -LiteralPath (Join-Path $RuntimeRoot 'CONFIG') `
        -Destination $appRoot -Recurse

    foreach ($form in @($manifest.forms)) {
        $dex = [string]$form.dex
        $baseSpecies = Join-Path $UpstreamRoot "RawAsset\Sprite\$dex"
        if (-not (Test-Path -LiteralPath $baseSpecies -PathType Container)) {
            throw "Pinned PMDO RawAsset species is missing: $baseSpecies"
        }
        Copy-Item -LiteralPath $baseSpecies -Destination (
            Join-Path $rawRoot 'Sprite') -Recurse

        $overlay = Join-Path $sourceRoot "sprite\$dex\0001"
        $target = Join-Path $rawRoot "Sprite\$dex\0001"
        if (-not (Test-Path -LiteralPath $overlay -PathType Container)) {
            throw "Pinned SpriteCollab form is missing: sprite/$dex/0001"
        }
        $verifiedPrefix = [IO.Path]::GetFullPath($rawRoot).TrimEnd('\') + '\'
        $verifiedTarget = [IO.Path]::GetFullPath($target)
        if (-not $verifiedTarget.StartsWith(
                $verifiedPrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Unsafe sprite overlay target: $verifiedTarget"
        }
        if (Test-Path -LiteralPath $verifiedTarget) {
            Remove-Item -LiteralPath $verifiedTarget -Recurse -Force
        }
        Copy-Item -LiteralPath $overlay -Destination (
            Split-Path -Parent $verifiedTarget) -Recurse
    }

    $runtime = Join-Path $RuntimeRoot 'PMDC.exe'
    if (-not (Test-Path -LiteralPath $runtime -PathType Leaf)) {
        throw "PMDO converter is missing: $runtime"
    }
    $assetArg = [IO.Path]::GetFullPath($assetRoot).TrimEnd('\') + '\'
    $rawArg = [IO.Path]::GetFullPath($rawRoot).TrimEnd('\') + '\'
    $appArg = [IO.Path]::GetFullPath($appRoot).TrimEnd('\') + '\'
    $convertOutput = @(& $runtime -asset $assetArg -raw $rawArg `
        -appdata $appArg -convert chara 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "PMDO sprite conversion failed.`n$($convertOutput -join [Environment]::NewLine)"
    }

    $questChara = Join-Path $QuestRoot 'Content\Chara'
    New-Item -ItemType Directory -Force -Path $questChara | Out-Null
    foreach ($form in @($manifest.forms)) {
        $dexNumber = [int]([string]$form.dex)
        $sourcePack = Join-Path $assetRoot "Content\Chara\$dexNumber.chara"
        if (-not (Test-Path -LiteralPath $sourcePack -PathType Leaf)) {
            throw "Converted Awakening sprite pack is missing: $sourcePack"
        }
        $sourceHash = (Get-FileHash -LiteralPath $sourcePack -Algorithm SHA256).Hash
        if ($sourceHash -cne [string]$form.outputSha256) {
            throw "Converted Awakening pack is not deterministic for $($form.species): $sourceHash."
        }
        Copy-Item -LiteralPath $sourcePack -Destination (
            Join-Path $questChara "$dexNumber.chara") -Force
    }
    $sourceIndex = Join-Path $assetRoot 'Content\Chara\index.idx'
    if (-not (Test-Path -LiteralPath $sourceIndex -PathType Leaf)) {
        throw 'Converted Awakening sprite index is missing.'
    }
    if ((Get-FileHash -LiteralPath $sourceIndex -Algorithm SHA256).Hash -cne
        [string]$manifest.indexSha256) {
        throw 'Converted Awakening sprite index is not deterministic.'
    }
    Copy-Item -LiteralPath $sourceIndex -Destination (
        Join-Path $questChara 'index.idx') -Force

    $licenseSource = Join-Path $sourceRoot (
        ([string]$manifest.licensePath).Replace('/', '\'))
    $licenseTarget = Join-Path $QuestRoot 'Licenses\SpriteCollab-CC-BY-NC-4.0.md'
    Copy-Item -LiteralPath $licenseSource -Destination $licenseTarget -Force

    [pscustomobject]@{
        Commit = [string]$manifest.commit
        SpeciesPacks = @($manifest.forms).Count
        Output = $questChara
        License = $licenseTarget
        Passed = $true
    }
}
finally {
    Remove-VerifiedTemp $tempRoot
}
