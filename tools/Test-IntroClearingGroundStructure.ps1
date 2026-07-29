[CmdletBinding()]
param(
    [string]$GroundPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss\Data\Ground\eota_intro_clearing.rsground')
)

$ErrorActionPreference = 'Stop'
$ground = Get-Content -LiteralPath $GroundPath -Raw | ConvertFrom-Json
$map = $ground.Object
if ($map.AssetName -cne 'eota_intro_clearing' -or $map.TexSize -ne 3) {
    throw 'Intro clearing identity or ForestCampSecret tile scale changed.'
}
if ($map.Layers.Count -ne 2) {
    throw 'Intro clearing must retain the ForestCampSecret base and foreground layers.'
}
foreach ($layer in $map.Layers) {
    if ($layer.Tiles.Count -ne 16 -or $layer.Tiles[0].Count -ne 12) {
        throw 'Intro clearing layers must remain 16x12 TexSize-3 tiles.'
    }
}
$baseFrames = @()
$frontFrames = @()
foreach ($x in 0..15) {
    foreach ($y in 0..11) {
        $baseFrames += @($map.Layers[0].Tiles[$x][$y].Layers |
            ForEach-Object Frames)
        $frontFrames += @($map.Layers[1].Tiles[$x][$y].Layers |
            ForEach-Object Frames)
    }
}
if ($baseFrames.Count -ne 192 -or
    @($baseFrames | Where-Object Sheet -cne 'ForestCampSecret').Count -ne 0) {
    throw 'Intro clearing base layer is not the complete ForestCampSecret crop.'
}
if ($frontFrames.Count -ne 113 -or
    @($frontFrames | Where-Object Sheet -cne 'ForestCampSecretFront').Count -ne 0) {
    throw 'Intro clearing foreground layer is not the ForestCampSecretFront crop.'
}
if ($map.obstacles.Count -ne 48 -or $map.obstacles[0].Count -ne 36) {
    throw 'Intro clearing collision grid must remain 48x36 cells.'
}
if ($map.Music -ne '' -or -not $map.NoSwitching) {
    throw 'The clearing must not start music or permit party switching.'
}
if ($null -eq $map.Background -or $null -eq $map.BlankBG -or
    $null -eq $map.rand -or $null -eq $map.Status -or
    $map.Background.BGAnim.FrameTime -lt 1 -or $map.rand.s.Count -ne 4) {
    throw 'The clearing is missing PMDO ground initialization fields.'
}

function Assert-PassablePoint([int]$X, [int]$Y) {
    $cellX = [int]($X / 8)
    $cellY = [int]($Y / 8)
    if ($cellX -lt 0 -or $cellY -lt 0 -or
        $cellX + 1 -ge $map.obstacles.Count -or
        $cellY + 1 -ge $map.obstacles[0].Count) {
        throw "Intro clearing route point $X,$Y lies outside the map."
    }
    foreach ($dx in 0..1) {
        foreach ($dy in 0..1) {
            if ([int]$map.obstacles[$cellX + $dx][$cellY + $dy].Tags -ne 0) {
                throw "Intro clearing route point $X,$Y intersects ForestCampSecret collision."
            }
        }
    }
}
foreach ($point in @(
    @(208,176), @(288,144), @(240,144), @(240,176), @(224,176),
    @(224,160), @(224,144), @(224,128), @(224,112), @(224,96), @(224,80))) {
    Assert-PassablePoint $point[0] $point[1]
}

$scene = $map.Entities[0]
if ($scene.GroundObjects.Count -ne 0 -or $scene.Spawners.Count -ne 0) {
    throw 'The clearing must not define exits or spawners; its transition remains scripted.'
}
$characters = @($scene.MapChars)
if ($characters.Count -ne 1 -or
    $characters[0].EntName -cne 'eota_intro_celebi' -or
    $characters[0].Data.BaseForm.Species -cne 'celebi' -or
    $characters[0].serializationLoc.X -ne 288 -or
    $characters[0].serializationLoc.Y -ne 144) {
    throw 'The provisional Celebi actor or its ForestCampSecret staging changed.'
}
$requiredMarkers = [ordered]@{
    eota_intro_entrance = @(208,176)
    eota_intro_player_found = @(208,176)
    eota_intro_celebi_start = @(288,144)
    eota_intro_departure = @(224,80)
}
$markers = @($scene.Markers)
if ($markers.Count -ne $requiredMarkers.Count) {
    throw 'Intro clearing marker count changed.'
}
foreach ($name in $requiredMarkers.Keys) {
    $marker = @($markers | Where-Object EntName -ceq $name)
    $expected = $requiredMarkers[$name]
    if ($marker.Count -ne 1 -or $marker[0].Collider.X -ne $expected[0] -or
        $marker[0].Collider.Y -ne $expected[1]) {
        throw "Intro clearing marker '$name' is missing or misplaced."
    }
}
if (@($markers | Where-Object EntName -notmatch '^eota_intro_').Count -ne 0) {
    throw 'All intro markers must retain the eota_intro_ prefix.'
}
[pscustomobject]@{
    Asset = $map.AssetName
    Size = '384x288'
    Tiles = '16x12 at TexSize 3'
    CollisionCells = '48x36'
    ForestCampSecret = $true
    TopExit = $true
    Markers = ($requiredMarkers.Keys -join ',')
    NoGroundExits = $true
    Passed = $true
}
