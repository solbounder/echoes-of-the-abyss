[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$source = Join-Path $UpstreamRoot 'DumpAsset\Data\Map\boss_beehive.rsmap'
$destinationDirectory = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Map'
$destination = Join-Path $destinationDirectory 'boss_beehive.rsmap'
$expectedHash = 'D4D7203A66321D08FB8ABA64E7E8B3410AE71A1210E3504949FDC78D689716F0'

if (-not (Test-Path -LiteralPath $source)) {
    throw "Pinned Origins boss map is missing: $source"
}
$actualHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
if ($actualHash -cne $expectedHash) {
    throw "Pinned boss_beehive hash changed: $actualHash"
}

$root = [IO.File]::ReadAllText($source, [Text.Encoding]::UTF8) | ConvertFrom-Json
$map = $root.Object
if ($map.AssetName -cne 'boss_beehive' -or @($map.MapTeams).Count -ne 1) {
    throw 'Origins boss_beehive structure changed.'
}
$players = @($map.MapTeams[0].Players)
if ($players.Count -lt 1 -or $players[0].BaseForm.Species -cne 'vespiquen') {
    throw 'Origins boss_beehive no longer starts with Vespiquen.'
}

# Preserve the compact authored arena and its collision, but project the same
# Mystifying Forest tiles used by Bramble Woods and remove the three adds.
$tilesets = [ordered]@{
    floor = 'mystifying_forest_floor'
    wall = 'mystifying_forest_wall'
    unbreakable = 'mystifying_forest_wall'
    water = 'mystifying_forest_secondary'
    lava = 'mystifying_forest_secondary'
    pit = 'mystifying_forest_secondary'
}
foreach ($entry in $tilesets.GetEnumerator()) {
    $texture = $map.TextureMap.($entry.Key)
    if ($null -eq $texture) { throw "boss_beehive is missing texture '$($entry.Key)'." }
    $texture.AutoTileset = $entry.Value
    if ($entry.Key -in @('water', 'lava', 'pit')) {
        $texture.Associates = @('mystifying_forest_floor')
    } else {
        $texture.Associates = @()
    }
}
$map.MapTeams[0].Players = @($players[0])
$map.Comment = 'EOTA early-boss override: one Vespiquen; Bramble Woods forest tiles; source DumpAsset 9d864d1425f002b051e7a54fffc639988d8ef9c9.'

[IO.Directory]::CreateDirectory($destinationDirectory) | Out-Null
$json = $root | ConvertTo-Json -Depth 100
[IO.File]::WriteAllText($destination, $json + [Environment]::NewLine,
    [Text.UTF8Encoding]::new($true))

[pscustomobject]@{
    SourceHash = $actualHash
    Destination = $destination
    Boss = 'vespiquen'
    EnemyCount = @($map.MapTeams[0].Players).Count
    FloorTileset = $map.TextureMap.floor.AutoTileset
    OutputHash = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
}
