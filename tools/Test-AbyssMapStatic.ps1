[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$questRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'
$scriptRoot = Join-Path $questRoot 'Data\Script\echoes_of_the_abyss'

function Read-Utf8([string]$Path) {
    return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
}
function Read-Json([string]$Path) { return (Read-Utf8 $Path) | ConvertFrom-Json }

$manifest = Read-Json (Join-Path $repoRoot 'assets\source\abyss-map\route.json')
$main = @($manifest.routes | Where-Object kind -eq 'main' | Sort-Object order)
$secret = @($manifest.routes | Where-Object kind -eq 'secret' | Sort-Object afterOrder, id)
$catalog = Read-Utf8 (Join-Path $scriptRoot 'generated\abyss_catalog.lua')
$campaign = Read-Utf8 (Join-Path $scriptRoot 'campaign.lua')
$mapLogic = Read-Utf8 (Join-Path $scriptRoot 'abyss_map.lua')
$mapGroundLogic = Read-Utf8 (Join-Path $scriptRoot 'ground\eota_abyss_route\init.lua')
$hub = Read-Utf8 (Join-Path $scriptRoot 'ground\eota_echohaven\init.lua')
$facilities = Read-Utf8 (Join-Path $scriptRoot 'facilities.lua')
$secretLogic = Read-Utf8 (Join-Path $scriptRoot 'secret_routes.lua')
$attempt = Read-Utf8 (Join-Path $scriptRoot 'attempt.lua')
$run = Read-Utf8 (Join-Path $scriptRoot 'run.lua')
$ground = Read-Json (Join-Path $questRoot 'Data\Ground\eota_abyss_route.rsground')
$hubZone = (Read-Json (Join-Path $questRoot 'Data\Zone\eota_echohaven.json')).Object
$conceptTile = Join-Path $questRoot 'Content\Tile\EOTA_Abyss_Concept.tile'
$markerTile = Join-Path $questRoot 'Content\Tile\EOTA_Abyss_Marker.tile'
$mapStrings = Read-Utf8 (Join-Path $scriptRoot 'ground\eota_abyss_route\strings.resx')
$mapStringsDe = Read-Utf8 (Join-Path $scriptRoot 'ground\eota_abyss_route\strings.de.resx')

if ($main.Count -ne 13 -or $secret.Count -ne 6 -or
    ([regex]::Matches($catalog, 'Challenge = true').Count -ne 4)) {
    throw 'The generated 13+6 route catalog or four-challenge contract failed.'
}
if (@($ground.Object.Layers).Count -ne 20 -or
    @($ground.Object.obstacles).Count -ne 126 -or
    @($ground.Object.obstacles[0]).Count -ne 216 -or
    $null -ne $ground.Object.ActiveChar -or
    @($ground.Object.obstacles | ForEach-Object { $_ } | Select-Object -First 1)[0][0].Tags -ne 1) {
    throw 'The Abyss GroundMap is not the generated, loadable input-solid 42x72 route map.'
}
$routeMarkerCount = 0
for ($index = 1; $index -lt @($ground.Object.Layers).Count; $index++) {
    $frames = @()
    foreach ($column in @($ground.Object.Layers[$index].Tiles)) {
        foreach ($tile in @($column)) {
            foreach ($animation in @($tile.Layers)) {
                $frames += @($animation.Frames)
            }
        }
    }
    if ($frames.Count -ne 1 -or $frames[0].Sheet -cne 'EOTA_Abyss_Marker' -or
        [int]$frames[0].TexLoc.X -ne 0 -or [int]$frames[0].TexLoc.Y -ne 0) {
        throw "Abyss route layer $index must contain exactly one yellow marker and no foreign tiles."
    }
    $routeMarkerCount++
}
if (!(Test-Path -LiteralPath $markerTile -PathType Leaf) -or
    (Get-Item -LiteralPath $markerTile).Length -lt 100) {
    throw 'The original-style yellow Abyss destination marker is missing.'
}
$base = $ground.Object.Layers[0]
if (!(Test-Path -LiteralPath $conceptTile -PathType Leaf) -or
    (Get-Item -LiteralPath $conceptTile).Length -lt 1MB -or
    $base.Name -cne 'abyss_base') {
    throw 'The approved Abyss concept tileset is missing from the quest.'
}
for ($x = 0; $x -lt 42; $x++) {
    for ($y = 0; $y -lt 72; $y++) {
        $frame = $base.Tiles[$x][$y].Layers[0].Frames[0]
        if ($frame.Sheet -cne 'EOTA_Abyss_Concept' -or
            [int]$frame.TexLoc.X -ne $x -or [int]$frame.TexLoc.Y -ne $y) {
            throw "Abyss concept base tile drifted at $x,$y."
        }
    }
}
$layerNames = @($ground.Object.Layers | ForEach-Object Name)
foreach ($name in @('abyss_base', 'abyss_main_01', 'abyss_main_13',
        'abyss_secret_01', 'abyss_secret_06')) {
    if ($layerNames -cnotcontains $name) { throw "Missing Abyss layer '$name'." }
}
if (@($hubZone.GroundMaps) -cnotcontains 'eota_abyss_route') {
    throw 'Echohaven does not index the Abyss GroundMap.'
}

foreach ($needle in @(
    'GAME:CutsceneMode(true)', 'GROUND:Hide', 'Campaign.SelectableEntries()',
    'menu.ChoiceChangedFunction', 'menu.UpdateFunction', 'map.ViewCenter',
    'GraphicsManager.Zoom = GameZoom.x2Far', "color('FFFF00'",
    'EOTA_ABYSS_REVIEW_ALL', 'player.CollisionDisabled = true',
    "input[InputType.Turn]", "text('Abyss_Page_Hint'",
    'context.SummaryPages', 'toggle_summary',
    'GROUND:MoveToPosition', 'GROUND:CharAnimateTurnTo',
    'GAME:IsInputDown(9)', 'GAME:IsInputDown(1)',
    'GAME:CutsceneMode(false)', 'Run.Start(entry.Id)')) {
    if ($mapLogic.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Abyss selection/travel flow is missing '$needle'."
    }
}
if (($mapStrings + $mapStringsDe) -notmatch 'Abyss_Page_Hint' -or
    $mapStringsDe -notmatch 'Y: Infoseite' -or
    $mapStringsDe -notmatch 'X halten: Karte') {
    throw 'The Abyss info pager or hold-X map-preview hint is missing.'
}
$runSelection = [regex]::Match($mapLogic,
    '(?s)function AbyssMap\.RunSelection\(map\)(.*?)\r?\nend').Groups[1].Value
if ($mapGroundLogic -match 'Story\.(?:Replay|BeforeExpedition)' -or
    $runSelection -match 'Story\.BeforeExpedition') {
    throw 'Town story playback must never run on the Abyss selection map.'
}
$returnToHub = [regex]::Match($mapLogic,
    '(?s)function AbyssMap\.ReturnToHub\(\)(.*?)\r?\nend').Groups[1].Value
if ($returnToHub -notmatch
    "GAME:EnterGroundMap\('eota_echohaven', 'entrance', false\)" -or
    $returnToHub -match
    "GAME:EnterGroundMap\('eota_echohaven', 'entrance', true\)") {
    throw 'Abyss recovery still preserves selection-map music in Echohaven.'
}
$beforeStory = $mapLogic.IndexOf("Story.BeforeExpedition('__abyss_map__')",
    [StringComparison]::Ordinal)
$enterMap = $mapLogic.IndexOf('GAME:EnterGroundMap(AbyssMap.MAP_ID',
    [StringComparison]::Ordinal)
if ($beforeStory -lt 0 -or $enterMap -lt 0 -or $beforeStory -gt $enterMap) {
    throw 'Pending town story is not flushed in Echohaven before entering the Abyss map.'
}
if ($mapLogic.IndexOf('GROUND:CharTurnTo(', [StringComparison]::Ordinal) -ge 0) {
    throw 'Abyss travel still calls the nonexistent GROUND:CharTurnTo method.'
}
if (($mapStrings + $mapStringsDe) -match 'Abyss_List_Entry[^\r\n]+Lv\.' -or
    ($mapStrings + $mapStringsDe) -notmatch '\{0\}\{1\}\{2\}') {
    throw 'The compact Abyss route list still duplicates the recommended level.'
}
$unlockPosition = $mapLogic.IndexOf('GAME:CutsceneMode(false)', [StringComparison]::Ordinal)
$startPosition = $mapLogic.LastIndexOf('Run.Start(entry.Id)', [StringComparison]::Ordinal)
if ($unlockPosition -lt 0 -or $startPosition -lt 0 -or $unlockPosition -gt $startPosition) {
    throw 'Cutscene input lock is not released before the dungeon save/start.'
}
$groundSavePosition = $run.IndexOf('GAME:GroundSave()', [StringComparison]::Ordinal)
$enterDungeonPosition = $run.IndexOf('GAME:EnterDungeon(', [StringComparison]::Ordinal)
if ($groundSavePosition -lt 0 -or $enterDungeonPosition -lt 0 -or
    $groundSavePosition -gt $enterDungeonPosition -or
    $mapGroundLogic.IndexOf('function eota_abyss_route.GameSave(map)', [StringComparison]::Ordinal) -lt 0 -or
    $mapGroundLogic -match '(?s)function eota_abyss_route\.GameSave\(map\).*?\berror\s*\(' -or
    $mapGroundLogic.IndexOf('AbyssMap.ReturnToHub()', [StringComparison]::Ordinal) -lt 0) {
    throw 'Confirmed Abyss selection cannot safely save the prepared attempt and reach EnterDungeon.'
}
$startGuard = [regex]::Match($run,
    '(?s)local function assert_start_allowed\(dungeon_id\)(.*?)\r?\nend').Groups[1].Value
$startRun = [regex]::Match($run,
    '(?s)function Run\.Start\(dungeon_id\)(.*?)\r?\nend').Groups[1].Value
if ($startGuard -notmatch
    'Recruitment\.PendingReveal\s*==\s*nil' -or
    $startGuard -match 'Construction\.PendingReveal' -or
    $startRun -match 'Construction\.PendingReveal|AcknowledgeReveal') {
    throw 'Dungeon start must preserve presentation-only construction reveals while still blocking pending recruitment.'
}
foreach ($needle in @(
    "Hub.OpenRunMenu('gate')", "open_expedition_exit('East_Expedition_Exit'",
    'EOTA.AbyssReturnPending', '1072, 384', '455, 294')) {
    if ($hub.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Echohaven Abyss entrance/return flow is missing '$needle'."
    }
}

foreach ($needle in @(
    'SecretRoutes.AvailableEntries()', 'SecretRoutes.Buy(entry.Id)',
    "Recovery.BackupMainSave('unlock_secret_route_'", 'GAME:GetPlayerMoney()',
    'GAME:RemoveFromPlayerMoney(entry.Price)', 'GAME:UnlockDungeon(id)',
    'Campaign.IsCompleted(predecessor.Id)')) {
    if (($facilities + $secretLogic).IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Noctowl secret-route transaction is missing '$needle'."
    }
}
if ($secretLogic -match 'SV\.EOTA\..*(Secret|Route)' -or
    $secretLogic -match 'Bank') {
    throw 'Secret route purchases must use native unlock state and wallet money only.'
}

$expectedRules = @{
    eota_tiny_tunnel = @{ Level=5; LevelCap=$true; KeepSkills=$false; Team=2; Money=$false; Bag=8; Treasure=$true }
    eota_wayward_wetlands = @{ Level=20; LevelCap=$true; KeepSkills=$true; Team=2; Money=$true; Bag=4; Treasure=$true }
    eota_geode_crevice = @{ Level=20; LevelCap=$true; KeepSkills=$false; Team=3; Money=$true; Bag=8; Treasure=$true }
    eota_sleeping_caldera = @{ Level=90; LevelCap=$false; KeepSkills=$false; Team=-1; Money=$false; Bag=0; Treasure=$true }
}
foreach ($route in $secret) {
    $zone = (Read-Json (Join-Path $questRoot ('Data\Zone\' + $route.id + '.json'))).Object
    $lastFloor = @($zone.Segments[0].Floors)[-1]
    $mapIds = @($lastFloor.GenSteps.Value | Where-Object { $null -ne $_.MapID } | ForEach-Object MapID)
    if ($zone.Released -ne $true -or $zone.NoEXP -ne $false -or [int]$zone.ExpPercent -le 0 -or
        $mapIds.Count -ne 1 -or $mapIds[0] -cne $route.boss) {
        throw "Generated secret zone '$($route.id)' has an invalid EXP/boss terminus contract."
    }
    $itemStep = @($zone.Segments[0].ZoneSteps | Where-Object {
        $_.'$type' -ceq 'RogueEssence.LevelGen.ItemSpawnZoneStep, RogueEssence'
    })
    $exclusivePool = if ($itemStep.Count -eq 1) {
        $itemStep[0].Spawns.PSObject.Properties['eota_exclusive'].Value
    } else { $null }
    $expectedExclusive = @($route.rareExclusiveItems | ForEach-Object { [string]$_ })
    $actualExclusive = @($exclusivePool.Spawns | ForEach-Object { [string]$_.Spawn.ID })
    $regularFloors = @($zone.Segments[0].Floors).Count - 1
    if ($null -eq $exclusivePool -or
        ($expectedExclusive -join ',') -cne ($actualExclusive -join ',') -or
        @($exclusivePool.SpawnRates.nodes).Count -ne 1 -or
        [int]$exclusivePool.SpawnRates.nodes[0].Item -ne 1 -or
        [int]$exclusivePool.SpawnRates.nodes[0].Range.Min -lt
            [Math]::Floor($regularFloors * 0.6) -or
        [int]$exclusivePool.SpawnRates.nodes[0].Range.Max -ne $regularFloors) {
        throw "Generated secret zone '$($route.id)' is missing its rare deep-floor exclusive item pool."
    }
    if ($expectedRules.ContainsKey([string]$route.id)) {
        $rules = $expectedRules[[string]$route.id]
        if ([int]$zone.Level -ne $rules.Level -or [bool]$zone.LevelCap -ne $rules.LevelCap -or
            [bool]$zone.KeepSkills -ne $rules.KeepSkills -or [int]$zone.TeamSize -ne $rules.Team -or
            [bool]$zone.MoneyRestrict -ne $rules.Money -or [int]$zone.BagRestrict -ne $rules.Bag -or
            [bool]$zone.KeepTreasure -ne $rules.Treasure) {
            throw "Challenge rules drifted for '$($route.id)'."
        }
    }
}

foreach ($needle in @(
    "entry.RouteKind == 'main' and entry.NextId ~= nil",
    "route.RouteKind == 'main' and not rewarded",
    "envelope.Outcome == 'victory' and route.RouteKind == 'main'")) {
    if (($run + $attempt).IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Secret/main settlement separation is missing '$needle'."
    }
}
$backupPosition = $attempt.IndexOf("Recovery.BackupMainSave('settle_attempt_'", [StringComparison]::Ordinal)
$reservePosition = $attempt.IndexOf('Attempt.ApplyReserveExp()', $backupPosition, [StringComparison]::Ordinal)
if ($reservePosition -lt $backupPosition) {
    throw 'Reserve EXP is not applied during post-EndDungeonRun reconciliation.'
}

[pscustomobject]@{
    Passed = $true
    MainRoutes = $main.Count
    SecretRoutes = $secret.Count
    ChallengeRoutes = $expectedRules.Count
    GroundLayers = @($ground.Object.Layers).Count
    YellowMarkers = $routeMarkerCount
    NativeUnlockState = $true
}
