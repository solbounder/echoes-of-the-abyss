[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
$dumpAsset = Join-Path $upstream 'DumpAsset'
$source = Join-Path $dumpAsset 'Data\Map\boss_beehive.rsmap'
$importer = Join-Path $PSScriptRoot 'New-EarlyBossMap.ps1'
$canonical = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Map\boss_beehive.rsmap'

$expectedProductCommit = 'f7f79d1b2ebaf13633a4387cdb8deba73353a533'
$expectedDumpAssetCommit = '9d864d1425f002b051e7a54fffc639988d8ef9c9'
$expectedSourceHash = 'D4D7203A66321D08FB8ABA64E7E8B3410AE71A1210E3504949FDC78D689716F0'
$expectedOutputHash = '10577D17DEA72A189C98662E108A2B2729BA03919F011469D1029DF4B1E5FA7B'

function Get-GitCommit([string]$Path) {
    $output = @(& git -C $Path rev-parse HEAD 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to read Git commit for '$Path': $($output -join [Environment]::NewLine)"
    }
    return $output[-1].ToString().Trim()
}

function Test-FilesByteEqual([string]$LeftPath, [string]$RightPath) {
    $left = Get-Item -LiteralPath $LeftPath
    $right = Get-Item -LiteralPath $RightPath
    if ($left.Length -ne $right.Length) { return $false }

    $leftStream = [IO.File]::OpenRead($left.FullName)
    $rightStream = [IO.File]::OpenRead($right.FullName)
    try {
        $leftBuffer = New-Object byte[] 65536
        $rightBuffer = New-Object byte[] 65536
        while ($true) {
            $leftRead = $leftStream.Read($leftBuffer, 0, $leftBuffer.Length)
            $rightRead = $rightStream.Read($rightBuffer, 0, $rightBuffer.Length)
            if ($leftRead -ne $rightRead) { return $false }
            if ($leftRead -eq 0) { return $true }
            for ($index = 0; $index -lt $leftRead; $index++) {
                if ($leftBuffer[$index] -ne $rightBuffer[$index]) { return $false }
            }
        }
    } finally {
        $leftStream.Dispose()
        $rightStream.Dispose()
    }
}

function Assert-BossMapContract([string]$Path) {
    $raw = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
    $root = $raw | ConvertFrom-Json
    $map = $root.Object
    if ($null -eq $map -or $map.AssetName -cne 'boss_beehive') {
        throw "Generated early boss map has the wrong asset ID: '$Path'."
    }
    $tileColumns = @($map.Tiles)
    if ($tileColumns.Count -ne 9 -or
        @($tileColumns | Where-Object { @($_).Count -ne 9 }).Count -ne 0) {
        throw "Generated boss_beehive is not an exact 9x9 tile map: '$Path'."
    }

    $teams = @($map.MapTeams)
    $players = @()
    if ($teams.Count -eq 1) { $players = @($teams[0].Players) }
    if ($teams.Count -ne 1 -or $players.Count -ne 1 -or
        $players[0].BaseForm.Species -cne 'vespiquen' -or
        @($map.AllyTeams).Count -ne 0 -or @($map.TeamSpawns).Count -ne 0) {
        throw "Generated boss_beehive must contain exactly one Vespiquen: '$Path'."
    }
    if ($raw -match '(?i)"Species"\s*:\s*"combee"') {
        throw "Generated boss_beehive still contains a Combee: '$Path'."
    }
    if (@($players[0].OnMapStarts).Count -lt 1) {
        throw "Generated Vespiquen has no OnMapStarts event: '$Path'."
    }

    $expectedTextures = [ordered]@{
        floor = 'mystifying_forest_floor'
        wall = 'mystifying_forest_wall'
        unbreakable = 'mystifying_forest_wall'
        water = 'mystifying_forest_secondary'
        lava = 'mystifying_forest_secondary'
        pit = 'mystifying_forest_secondary'
    }
    foreach ($entry in $expectedTextures.GetEnumerator()) {
        $texture = $map.TextureMap.($entry.Key)
        if ($null -eq $texture -or $texture.AutoTileset -cne $entry.Value) {
            throw "Generated boss_beehive has the wrong '$($entry.Key)' TextureMap ID: '$Path'."
        }
        $associates = @($texture.Associates)
        if ($entry.Key -in @('water', 'lava', 'pit')) {
            if ($associates.Count -ne 1 -or
                $associates[0] -cne 'mystifying_forest_floor') {
                throw "Generated boss_beehive has invalid '$($entry.Key)' associates: '$Path'."
            }
        } elseif ($associates.Count -ne 0) {
            throw "Generated boss_beehive has unexpected '$($entry.Key)' associates: '$Path'."
        }
    }
}

function Invoke-IsolatedImporter([string]$Root) {
    $toolDirectory = Join-Path $Root 'tools'
    [IO.Directory]::CreateDirectory($toolDirectory) | Out-Null
    $isolatedImporter = Join-Path $toolDirectory 'New-EarlyBossMap.ps1'
    Copy-Item -LiteralPath $importer -Destination $isolatedImporter
    & $isolatedImporter -UpstreamRoot $upstream | Out-Null
    return Join-Path $Root 'quest\Echoes_of_the_Abyss\Data\Map\boss_beehive.rsmap'
}

function Remove-VerifiedTempRoot([string]$Path) {
    $fullPath = [IO.Path]::GetFullPath($Path).TrimEnd(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar)
    $tempPrefix = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $leaf = Split-Path -Leaf $fullPath
    if (-not $fullPath.StartsWith($tempPrefix, [StringComparison]::OrdinalIgnoreCase) -or
        -not $leaf.StartsWith('eota-early-boss-map-', [StringComparison]::Ordinal)) {
        throw "Refusing to recursively remove unverified early-boss test root '$fullPath'."
    }
    if (Test-Path -LiteralPath $fullPath) {
        Remove-Item -LiteralPath $fullPath -Recurse -Force
    }
}

if (-not (Test-Path -LiteralPath $importer -PathType Leaf)) {
    throw "Early boss map importer is missing at '$importer'."
}
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
    throw "Pinned Origins boss map is missing at '$source'."
}
if (-not (Test-Path -LiteralPath $canonical -PathType Leaf)) {
    throw "Versioned EOTA boss_beehive is missing at '$canonical'."
}
if ((Get-GitCommit $upstream) -cne $expectedProductCommit) {
    throw "Unexpected PMDODump commit; expected '$expectedProductCommit'."
}
if ((Get-GitCommit $dumpAsset) -cne $expectedDumpAssetCommit) {
    throw "Unexpected DumpAsset commit; expected '$expectedDumpAssetCommit'."
}
$sourceHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
if ($sourceHash -cne $expectedSourceHash) {
    throw "Pinned boss_beehive source hash mismatch. Expected '$expectedSourceHash', got '$sourceHash'."
}
$canonicalHashBefore = (Get-FileHash -LiteralPath $canonical -Algorithm SHA256).Hash
if ($canonicalHashBefore -cne $expectedOutputHash) {
    throw "Versioned boss_beehive hash mismatch. Expected '$expectedOutputHash', got '$canonicalHashBefore'."
}

$tempRoot = Join-Path ([IO.Path]::GetTempPath()) (
    'eota-early-boss-map-' + [Guid]::NewGuid().ToString('N'))
try {
    $first = Invoke-IsolatedImporter (Join-Path $tempRoot 'first')
    $second = Invoke-IsolatedImporter (Join-Path $tempRoot 'second')
    foreach ($path in @($first, $second)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Isolated early-boss import omitted '$path'."
        }
        $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        if ($hash -cne $expectedOutputHash) {
            throw "Isolated early-boss import hash mismatch for '$path': '$hash'."
        }
        Assert-BossMapContract $path
    }
    if (-not (Test-FilesByteEqual $first $second)) {
        throw 'Two isolated early-boss imports are not byte-identical.'
    }
    if (-not (Test-FilesByteEqual $first $canonical)) {
        throw 'The isolated early-boss import differs from the versioned boss_beehive.'
    }
    Assert-BossMapContract $canonical

    $canonicalHashAfter = (Get-FileHash -LiteralPath $canonical -Algorithm SHA256).Hash
    if ($canonicalHashAfter -cne $canonicalHashBefore) {
        throw 'The isolated early-boss test mutated the versioned boss_beehive.'
    }

    [pscustomobject]@{
        ProductCommit = $expectedProductCommit
        DumpAssetCommit = $expectedDumpAssetCommit
        SourceSHA256 = $sourceHash
        OutputSHA256 = $canonicalHashAfter
        Asset = 'boss_beehive'
        Tiles = '9x9'
        Boss = 'vespiquen'
        EnemyCount = 1
        FloorTileset = 'mystifying_forest_floor'
        ImportsByteIdentical = $true
        CanonicalUnchanged = $true
        Passed = $true
    }
} finally {
    Remove-VerifiedTempRoot $tempRoot
}
