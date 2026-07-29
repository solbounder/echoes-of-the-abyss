[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content (Join-Path $repoRoot 'assets\source\abyss-map\route.json') -Raw |
    ConvertFrom-Json
$zoneRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Zone'

function Get-FloorCount([object]$Segment) {
    if ($Segment.'$type' -ceq 'RogueEssence.LevelGen.RangeDictSegment, RogueEssence') {
        return [int](($Segment.Floors.nodes | ForEach-Object { [int]$_.Range.Max } |
            Measure-Object -Maximum).Maximum)
    }
    return @($Segment.Floors).Count
}

function Get-RegularFloorTemplates([object]$Segment) {
    if ($Segment.'$type' -ceq 'RogueEssence.LevelGen.RangeDictSegment, RogueEssence') {
        return @($Segment.Floors.nodes | Select-Object -SkipLast 1 | ForEach-Object Item)
    }
    return @($Segment.Floors | Select-Object -SkipLast 1)
}

foreach ($route in $manifest.routes) {
    $order = if ($route.kind -ceq 'main') { [int]$route.order } else { [int]$route.afterOrder }
    $expectedStart = 75 + (($order - 1) * 50)
    $expectedAdd = 4 + (($order - 1) * 3)
    $zone = (Get-Content (Join-Path $zoneRoot ($route.id + '.json')) -Raw |
        ConvertFrom-Json).Object
    $money = @($zone.Segments.ZoneSteps | Where-Object { $_.'$type' -like '*MoneySpawnZoneStep*' })
    if ($money.Count -lt 1) { throw "Route '$($route.id)' has no floor-money step." }
    foreach ($step in $money) {
        if ($step.StartAmount.Min -ne $expectedStart -or
            $step.StartAmount.Max -ne $expectedStart + 5 -or
            $step.AddAmount.Min -ne $expectedAdd -or
            $step.AddAmount.Max -ne $expectedAdd + 4) {
            throw "Route '$($route.id)' has the wrong depth-scaled money budget."
        }
    }
}

$flyaway = (Get-Content (Join-Path $zoneRoot 'eota_flyaway_cliffs.json') -Raw |
    ConvertFrom-Json).Object
if ((Get-FloorCount $flyaway.Segments[0]) -ne 30) {
    throw 'Flyaway Cliffs must contain 29 regular floors and one boss floor.'
}

$faultline = (Get-Content (Join-Path $zoneRoot 'eota_faultline_ridge.json') -Raw |
    ConvertFrom-Json).Object
$compactFloors = 0
foreach ($floor in @(Get-RegularFloorTemplates $faultline.Segments[0])) {
    $init = @($floor.GenSteps.Value | Where-Object { $_.'$type' -like '*InitGridPlanStep*' })
    $water = @($floor.GenSteps.Value | Where-Object { $_.'$type' -like '*PerlinWaterStep*' })
    if ($init.Count -ne 1 -or $init[0].CellWidth -ne 10 -or
        $init[0].CellHeight -ne 8 -or $init[0].CellX -ne 5 -or
        $init[0].CellY -ne 4 -or $water.Count -gt 1 -or
        ($water.Count -eq 1 -and ($water[0].WaterPercent.Min -ne 12 -or
            $water[0].WaterPercent.Max -ne 12))) {
        throw 'Faultline Ridge still contains the oversized or hollow generator contract.'
    }
    $compactFloors++
}

foreach ($id in @('eota_bramble_woods', 'eota_faultline_ridge',
        'eota_flyaway_cliffs', 'eota_copper_quarry')) {
    $zone = (Get-Content (Join-Path $zoneRoot ($id + '.json')) -Raw |
        ConvertFrom-Json).Object
    foreach ($floor in @(Get-RegularFloorTemplates $zone.Segments[0])) {
        $traps = @($floor.GenSteps.Value | Where-Object {
            $_.'$type' -like '*RandomRoomSpawnStep*EffectTile*' -and
            $_.Spawn.'$type' -like '*ContextSpawner*EffectTile*'
        })
        foreach ($step in $traps) {
            if ($step.Spawn.Amount.Min -lt 0 -or $step.Spawn.Amount.Max -gt 5) {
                throw "Early trap budget is too high in '$id'."
            }
        }
    }
}

[pscustomobject]@{
    Routes = @($manifest.routes).Count
    FlyawayFloors = Get-FloorCount $flyaway.Segments[0]
    CompactFaultlineFloors = $compactFloors
    MoneyProgression = '75 + 50 per main-order tier'
    EarlyTrapMaximum = 5
    Passed = $true
}
