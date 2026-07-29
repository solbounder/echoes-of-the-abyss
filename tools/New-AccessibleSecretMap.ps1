[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$source = Join-Path $UpstreamRoot 'DumpAsset\Data\Map\special_rby_fossil.rsmap'
$destinationDirectory = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Map'
$destination = Join-Path $destinationDirectory 'special_rby_fossil.rsmap'
$expectedHash = '17918002A2EA36678AD2CF1C1AD04849F3E9A200D129EF29F6C1934F3C13A278'

if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
    throw "Pinned Origins secret-room map is missing: $source"
}
$actualHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
if ($actualHash -cne $expectedHash) {
    throw "Pinned special_rby_fossil hash changed: $actualHash"
}

$root = [IO.File]::ReadAllText($source, [Text.Encoding]::UTF8) | ConvertFrom-Json
$map = $root.Object
if ($map.AssetName -cne 'special_rby_fossil' -or
    @($map.Tiles).Count -ne 18 -or @($map.Tiles[0]).Count -ne 18) {
    throw 'Origins special_rby_fossil structure changed.'
}
if ($map.EntryPoints[0].Loc.X -ne 8 -or $map.EntryPoints[0].Loc.Y -ne 12 -or
    $map.Tiles[7][8].Effect.ID -cne 'stairs_go_up') {
    throw 'Origins special_rby_fossil entry or return stair changed.'
}
foreach ($loc in @(@(7, 11), @(7, 9))) {
    if ($map.Tiles[$loc[0]][$loc[1]].Data.ID -cne 'wall') {
        throw "Expected a wall at ($($loc[0]),$($loc[1]))."
    }
}
if ($map.Tiles[7][10].Data.ID -cne 'floor') {
    throw 'Expected the pinned floor template at (7,10).'
}

# The original room seals its ordinary-movement entrance behind two wall tiles.
# Copy only terrain data from the adjacent authored floor; effects and every
# other map property remain untouched.
foreach ($loc in @(@(7, 11), @(7, 9))) {
    $map.Tiles[$loc[0]][$loc[1]].Data =
        ($map.Tiles[7][10].Data | ConvertTo-Json -Depth 100 | ConvertFrom-Json)
}

[IO.Directory]::CreateDirectory($destinationDirectory) | Out-Null
$json = $root | ConvertTo-Json -Depth 100
[IO.File]::WriteAllText($destination, $json + [Environment]::NewLine,
    [Text.UTF8Encoding]::new($true))

[pscustomobject]@{
    SourceHash = $actualHash
    Destination = $destination
    OpenedTiles = '7,11;7,9'
    Entry = '8,12'
    ReturnStair = '7,8'
    OutputHash = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
}
