[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
$dumpAsset = Join-Path $upstream 'DumpAsset'
$source = Join-Path $dumpAsset 'Data\Map\special_rby_fossil.rsmap'
$importer = Join-Path $PSScriptRoot 'New-AccessibleSecretMap.ps1'
$canonical = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Map\special_rby_fossil.rsmap'
$expectedProductCommit = 'f7f79d1b2ebaf13633a4387cdb8deba73353a533'
$expectedDumpAssetCommit = '9d864d1425f002b051e7a54fffc639988d8ef9c9'
$expectedSourceHash = '17918002A2EA36678AD2CF1C1AD04849F3E9A200D129EF29F6C1934F3C13A278'
$expectedOutputHash = 'BAAA5407E3D7D16CDB15BCFB9C0E627978DBE8EADBCEE0E7E80F61EE07F8A5E8'

function Get-GitCommit([string]$Path) {
    $output = @(& git -C $Path rev-parse HEAD 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Unable to read Git commit for '$Path'." }
    return $output[-1].ToString().Trim()
}

function Test-FilesByteEqual([string]$LeftPath, [string]$RightPath) {
    $left = Get-Item -LiteralPath $LeftPath
    $right = Get-Item -LiteralPath $RightPath
    return $left.Length -eq $right.Length -and
        (Get-FileHash -LiteralPath $LeftPath -Algorithm SHA256).Hash -ceq
        (Get-FileHash -LiteralPath $RightPath -Algorithm SHA256).Hash
}

function Assert-MapContract([string]$Path, [string]$SourcePath) {
    $generated = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8) | ConvertFrom-Json
    $original = [IO.File]::ReadAllText($SourcePath, [Text.Encoding]::UTF8) | ConvertFrom-Json
    $map = $generated.Object
    $sourceMap = $original.Object
    if ($map.AssetName -cne 'special_rby_fossil' -or @($map.Tiles).Count -ne 18 -or
        @($map.Tiles | Where-Object { @($_).Count -ne 18 }).Count -ne 0) {
        throw "Generated secret room has the wrong identity or size: '$Path'."
    }
    if ($map.EntryPoints[0].Loc.X -ne 8 -or $map.EntryPoints[0].Loc.Y -ne 12 -or
        $map.Tiles[7][8].Effect.ID -cne 'stairs_go_up') {
        throw "Generated secret room changed its entry or return stair: '$Path'."
    }

    $terrainChanges = @()
    for ($x = 0; $x -lt 18; $x++) {
        for ($y = 0; $y -lt 18; $y++) {
            $beforeData = $sourceMap.Tiles[$x][$y].Data | ConvertTo-Json -Depth 100 -Compress
            $afterData = $map.Tiles[$x][$y].Data | ConvertTo-Json -Depth 100 -Compress
            if ($beforeData -cne $afterData) { $terrainChanges += "$x,$y" }
            $beforeEffect = $sourceMap.Tiles[$x][$y].Effect | ConvertTo-Json -Depth 100 -Compress
            $afterEffect = $map.Tiles[$x][$y].Effect | ConvertTo-Json -Depth 100 -Compress
            if ($beforeEffect -cne $afterEffect) {
                throw "Generated secret room changed the effect at ($x,$y): '$Path'."
            }
        }
    }
    if (($terrainChanges -join ';') -cne '7,9;7,11') {
        throw "Expected exactly terrain changes 7,9 and 7,11; got '$($terrainChanges -join ';')'."
    }
    foreach ($loc in @(@(7, 9), @(7, 11))) {
        if ($map.Tiles[$loc[0]][$loc[1]].Data.ID -cne 'floor') {
            throw "Generated secret room did not open ($($loc[0]),$($loc[1]))."
        }
    }

    $queue = [Collections.Generic.Queue[object]]::new()
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $queue.Enqueue(@(8, 12))
    [void]$seen.Add('8,12')
    while ($queue.Count -gt 0) {
        $loc = $queue.Dequeue()
        foreach ($delta in @(@(1,0), @(-1,0), @(0,1), @(0,-1))) {
            $nx = $loc[0] + $delta[0]
            $ny = $loc[1] + $delta[1]
            $key = "$nx,$ny"
            if ($nx -ge 0 -and $ny -ge 0 -and $nx -lt 18 -and $ny -lt 18 -and
                $map.Tiles[$nx][$ny].Data.ID -ceq 'floor' -and $seen.Add($key)) {
                $queue.Enqueue(@($nx, $ny))
            }
        }
    }
    if (-not $seen.Contains('7,8')) {
        throw "The return stair is not reachable from the entry by ordinary floor movement: '$Path'."
    }
}

function Invoke-IsolatedImporter([string]$Root) {
    $toolDirectory = Join-Path $Root 'tools'
    [IO.Directory]::CreateDirectory($toolDirectory) | Out-Null
    $isolatedImporter = Join-Path $toolDirectory 'New-AccessibleSecretMap.ps1'
    Copy-Item -LiteralPath $importer -Destination $isolatedImporter
    & $isolatedImporter -UpstreamRoot $upstream | Out-Null
    return Join-Path $Root 'quest\Echoes_of_the_Abyss\Data\Map\special_rby_fossil.rsmap'
}

function Remove-VerifiedTempRoot([string]$Path) {
    $full = [IO.Path]::GetFullPath($Path)
    $temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
    if (-not $full.StartsWith($temp, [StringComparison]::OrdinalIgnoreCase) -or
        (Split-Path -Leaf $full) -notlike 'eota-secret-map-*') {
        throw "Refusing to remove unverified test root '$full'."
    }
    if (Test-Path -LiteralPath $full) { Remove-Item -LiteralPath $full -Recurse -Force }
}

if ((Get-GitCommit $upstream) -cne $expectedProductCommit -or
    (Get-GitCommit $dumpAsset) -cne $expectedDumpAssetCommit) {
    throw 'Pinned PMDODump or DumpAsset commit changed.'
}
if ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -cne $expectedSourceHash) {
    throw 'Pinned special_rby_fossil source hash changed.'
}
if (-not (Test-Path -LiteralPath $canonical -PathType Leaf)) {
    throw "Versioned EOTA secret room is missing at '$canonical'."
}
if ((Get-FileHash -LiteralPath $canonical -Algorithm SHA256).Hash -cne $expectedOutputHash) {
    throw 'Versioned special_rby_fossil output hash changed.'
}

$zoneFiles = @(
    'quest\Echoes_of_the_Abyss\Data\Zone\eota_faultline_ridge.json',
    'quest\Echoes_of_the_Abyss\Data\Zone\eota_copper_quarry.json'
)
foreach ($relative in $zoneFiles) {
    $raw = [IO.File]::ReadAllText((Join-Path $repoRoot $relative), [Text.Encoding]::UTF8)
    if ($raw -notmatch '"MapID"\s*:\s*"special_rby_fossil"') {
        throw "Zone '$relative' no longer references special_rby_fossil."
    }
}

$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('eota-secret-map-' + [Guid]::NewGuid().ToString('N'))
try {
    $first = Invoke-IsolatedImporter (Join-Path $tempRoot 'first')
    $second = Invoke-IsolatedImporter (Join-Path $tempRoot 'second')
    foreach ($path in @($first, $second, $canonical)) {
        Assert-MapContract $path $source
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -cne $expectedOutputHash) {
            throw "Secret-room output hash mismatch for '$path'."
        }
    }
    if (-not (Test-FilesByteEqual $first $second) -or
        -not (Test-FilesByteEqual $first $canonical)) {
        throw 'Secret-room imports are not byte-identical to the canonical asset.'
    }
    [pscustomobject]@{
        ProductCommit = $expectedProductCommit
        DumpAssetCommit = $expectedDumpAssetCommit
        SourceSHA256 = $expectedSourceHash
        OutputSHA256 = $expectedOutputHash
        TerrainChanges = '7,9;7,11'
        EntryToReturnStairReachable = $true
        ReferencingZones = 2
        Passed = $true
    }
} finally {
    Remove-VerifiedTempRoot $tempRoot
}
