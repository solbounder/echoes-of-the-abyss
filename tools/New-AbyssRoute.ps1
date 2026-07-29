[CmdletBinding()]
param(
    [string]$ManifestPath,
    [string]$QuestRoot,
    [string]$OutputPath,
    [string]$CatalogPath,
    [switch]$UpdateHubZone
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if (!$ManifestPath) { $ManifestPath = Join-Path $repoRoot 'assets\source\abyss-map\route.json' }
if (!$QuestRoot) { $QuestRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss' }

$MapWidth = 42
$MapHeight = 72
$TexSize = 3
$TilePixels = 24
$StartX = 648
$StartY = 96
$MainX = @(648, 624, 648, 600, 624, 600, 576, 600, 576, 552, 576, 552, 528)
$LeftBranchOffset = 216
$RightBranchOffset = 144
$MinimumLandColumns = 30
$MaximumLandColumns = 36

function Write-Utf8NoBom([string]$Path, [string]$Text) {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Path) | Out-Null
    $normalized = $Text.Replace("`r`n", "`n").TrimEnd() + "`n"
    [IO.File]::WriteAllText($Path, $normalized, (New-Object Text.UTF8Encoding($false)))
}

function Read-Json([string]$Path) {
    return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8) | ConvertFrom-Json
}

function Copy-Value([object]$Value) {
    if ($null -eq $Value) { return $null }
    return $Value | ConvertTo-Json -Depth 100 -Compress | ConvertFrom-Json
}

function New-EmptyTile {
    return [pscustomobject][ordered]@{
        AutoTileset = ''
        Associates = @()
        Layers = @()
        NeighborCode = -1
    }
}

function New-TileGrid {
    $columns = [object[]]::new($MapWidth)
    for ($x = 0; $x -lt $MapWidth; $x++) {
        $column = [object[]]::new($MapHeight)
        for ($y = 0; $y -lt $MapHeight; $y++) { $column[$y] = New-EmptyTile }
        $columns[$x] = $column
    }
    return $columns
}

function New-MapLayer([string]$Name, [int]$Index) {
    return [pscustomobject][ordered]@{
        Name = $Name
        Layer = $Index
        Visible = $true
        Tiles = New-TileGrid
    }
}

function Copy-Crop([object]$SourceLayer, [object]$DestinationLayer,
    [int]$DestinationX, [int]$DestinationY, [int]$CropWidth = 8,
    [int]$CropHeight = 4) {
    $sourceWidth = @($SourceLayer.Tiles).Count
    $sourceHeight = @($SourceLayer.Tiles[0]).Count
    $sourceX = [Math]::Max(0, [Math]::Floor(($sourceWidth - $CropWidth) / 2))
    $sourceY = [Math]::Max(0, [Math]::Floor(($sourceHeight - $CropHeight) / 2))
    for ($x = 0; $x -lt $CropWidth; $x++) {
        for ($y = 0; $y -lt $CropHeight; $y++) {
            if ($DestinationX + $x -ge 0 -and $DestinationX + $x -lt $MapWidth -and
                $DestinationY + $y -ge 0 -and $DestinationY + $y -lt $MapHeight) {
                $DestinationLayer.Tiles[$DestinationX + $x][$DestinationY + $y] =
                    Copy-Value $SourceLayer.Tiles[$sourceX + $x][$sourceY + $y]
            }
        }
    }
}

function Add-PathPoint([System.Collections.ArrayList]$Points, [int]$X, [int]$Y) {
    if ($Points.Count -eq 0 -or $Points[$Points.Count - 1].X -ne $X -or
        $Points[$Points.Count - 1].Y -ne $Y) {
        [void]$Points.Add([pscustomobject]@{ X = $X; Y = $Y })
    }
}

function Add-TravelSegment([System.Collections.ArrayList]$Points,
    [int]$TargetX, [int]$TargetY) {
    $last = $Points[$Points.Count - 1]
    $x = [int]$last.X
    $y = [int]$last.Y
    while ($x -ne $TargetX -or $y -ne $TargetY) {
        $dx = $TargetX - $x
        $dy = $TargetY - $y
        if ($dx -ne 0) { $x += [Math]::Sign($dx) * [Math]::Min(16, [Math]::Abs($dx)) }
        if ($dy -ne 0) { $y += [Math]::Sign($dy) * [Math]::Min(16, [Math]::Abs($dy)) }
        Add-PathPoint $Points $x $y
    }
}

function New-TravelPath([object]$Route, [object]$Placement) {
    $points = New-Object System.Collections.ArrayList
    Add-PathPoint $points $StartX $StartY
    $lastOrder = if ($Route.kind -eq 'main') { [int]$Route.order } else { [int]$Route.afterOrder }
    for ($order = 1; $order -le $lastOrder; $order++) {
        $checkpointY = 144 + (($order - 1) * 110)
        Add-TravelSegment $points ([int]$MainX[$order - 1]) $checkpointY
    }
    if ($Route.kind -eq 'secret') {
        Add-TravelSegment $points $Placement.CenterX $Placement.CenterY
    }
    return @($points)
}

function Get-Placement([object]$Route) {
    if ($Route.kind -eq 'main') {
        $centerX = [int]$MainX[[int]$Route.order - 1]
        $centerY = 144 + (([int]$Route.order - 1) * 110)
    }
    else {
        $anchorX = [int]$MainX[[int]$Route.afterOrder - 1]
        $centerX = if ($Route.side -eq 'left') {
            $anchorX - $LeftBranchOffset
        }
        else {
            $anchorX + $RightBranchOffset
        }
        $centerX = [Math]::Max(144, [Math]::Min(720, $centerX))
        $centerY = 144 + (([int]$Route.afterOrder - 1) * 110) + 50
    }
    return [pscustomobject]@{
        CenterX = $centerX
        CenterY = $centerY
        CropX = [Math]::Round($centerX / $TilePixels) - 4
        CropY = [Math]::Round($centerY / $TilePixels) - 2
        CameraX = [Math]::Max(320, [Math]::Min(688, $centerX))
        CameraY = [Math]::Max(240, [Math]::Min(1488, $centerY))
    }
}

function ConvertTo-LuaBool([bool]$Value) { if ($Value) { return 'true' } return 'false' }

function Get-Rules([object]$Route) {
    $rules = [ordered]@{
        LevelCap = $false; KeepSkills = $false; TeamRestrict = $false
        TeamSize = -1; MoneyRestrict = $false; BagRestrict = -1
        KeepTreasure = $false
    }
    if ($null -ne $Route.rules) {
        $rules.LevelCap = [bool]$Route.rules.levelCap
        $rules.KeepSkills = [bool]$Route.rules.keepSkills
        $rules.TeamRestrict = [bool]$Route.rules.teamRestrict
        $rules.TeamSize = [int]$Route.rules.teamSize
        $rules.MoneyRestrict = [bool]$Route.rules.moneyRestrict
        $rules.BagRestrict = [int]$Route.rules.bagRestrict
        $rules.KeepTreasure = [bool]$Route.rules.keepTreasure
    }
    return [pscustomobject]$rules
}

function ConvertTo-LuaRules([object]$Rules) {
    return ('{ LevelCap = ' + (ConvertTo-LuaBool $Rules.LevelCap) +
        ', KeepSkills = ' + (ConvertTo-LuaBool $Rules.KeepSkills) +
        ', TeamRestrict = ' + (ConvertTo-LuaBool $Rules.TeamRestrict) +
        ', TeamSize = ' + $Rules.TeamSize +
        ', MoneyRestrict = ' + (ConvertTo-LuaBool $Rules.MoneyRestrict) +
        ', BagRestrict = ' + $Rules.BagRestrict +
        ', KeepTreasure = ' + (ConvertTo-LuaBool $Rules.KeepTreasure) + ' }')
}

$manifest = [IO.Path]::GetFullPath($ManifestPath)
$quest = [IO.Path]::GetFullPath($QuestRoot)
if (!(Test-Path -LiteralPath $manifest -PathType Leaf)) { throw "Manifest missing: $manifest" }
$doc = Read-Json $manifest
$main = @($doc.routes | Where-Object kind -eq 'main' | Sort-Object order)
$secret = @($doc.routes | Where-Object kind -eq 'secret' | Sort-Object afterOrder, id)
if ($doc.schemaVersion -ne 1 -or @($doc.depths).Count -ne 7 -or
    $main.Count -ne 13 -or $secret.Count -ne 6) {
    throw 'Route manifest must contain schemaVersion 1, seven depths, 13 main routes and six secret routes.'
}

if ($null -eq $doc.layout -or @($doc.layout.mainX).Count -ne 13) {
    throw 'Route manifest must define the one-sided 13-node Abyss layout.'
}
$MapWidth = [int]$doc.layout.mapWidth
$MapHeight = [int]$doc.layout.mapHeight
$StartX = [int]$doc.layout.start.x
$StartY = [int]$doc.layout.start.y
$MainX = @($doc.layout.mainX | ForEach-Object { [int]$_ })
$LeftBranchOffset = [int]$doc.layout.leftBranchOffset
$RightBranchOffset = [int]$doc.layout.rightBranchOffset
$MinimumLandColumns = [int]$doc.layout.minimumLandColumns
$MaximumLandColumns = [int]$doc.layout.maximumLandColumns
if ($MapWidth -lt 30 -or $MapHeight -lt 60 -or $StartX -le 0 -or $StartY -le 0 -or
    $MinimumLandColumns -lt 20 -or $MaximumLandColumns -ge $MapWidth -or
    $MinimumLandColumns -gt $MaximumLandColumns) {
    throw 'Abyss layout dimensions are invalid.'
}

$ids = @{}
foreach ($route in @($main + $secret)) {
    if ($route.id -notmatch '^eota_[a-z0-9_]+$' -or $ids.ContainsKey($route.id) -or
        $route.sourceHash -notmatch '^[0-9A-F]{64}$' -or
        $route.bossHash -notmatch '^[0-9A-F]{64}$' -or
        [int]$route.level -lt 1) { throw "Invalid route '$($route.id)'." }
    $ids[$route.id] = $true
}
for ($index = 0; $index -lt $main.Count; $index++) {
    if ([int]$main[$index].order -ne $index + 1) { throw 'Main route order must be exactly 1 through 13.' }
}
foreach ($route in $secret) {
    if ([int]$route.price -le 0 -or [int]$route.afterOrder -lt 1 -or
        $route.side -notin @('left', 'right')) { throw "Invalid secret route '$($route.id)'." }
}

if (!$OutputPath) { $OutputPath = Join-Path $quest 'Data\Ground\eota_abyss_route.rsground' }
if (!$CatalogPath) { $CatalogPath = Join-Path $quest 'Data\Script\echoes_of_the_abyss\generated\abyss_catalog.lua' }
$groundDirectory = Join-Path $quest 'Data\Ground'
$darkness = Read-Json (Join-Path $groundDirectory 'darkness_ridge.rsground')
$mapDocument = Copy-Value $darkness
$map = $mapDocument.Object
$map.TexSize = $TexSize
$map.Name.DefaultText = 'Abyss Routes'
$map.Name.LocalTexts = [pscustomobject]@{ de = 'Routen des Abgrunds' }
$map.Released = $true
$map.Comment = 'Generated by tools/New-AbyssRoute.ps1 from assets/source/abyss-map/route.json.'
$map.AssetName = 'eota_abyss_route'
$map.Music = 'Cryptic Cave.ogg'
$map.NoSwitching = $true
$map.ViewCenter = $null
$map.ViewOffset = @{ X = 0; Y = 0 }
$map.ActiveChar = $null
$map.Decorations = @([pscustomobject][ordered]@{ Name = 'Abyss decorations'; Layer = 0; Visible = $true; Anims = @() })
$entityLayer = [pscustomobject][ordered]@{
    Name = 'Abyss route entities'
    Visible = $true
    MapChars = @()
    GroundObjects = @()
    Spawners = @()
    Markers = @(
    [pscustomobject][ordered]@{ EntName = 'entrance'; Direction = 4; EntEnabled = $true; EntOrder = 0; InteractOrder = 0; triggerType = 0; Collider = [pscustomobject]@{ X = $StartX - 8; Y = $StartY - 8; Width = 16; Height = 16 } },
    [pscustomobject][ordered]@{ EntName = 'abyss_start'; Direction = 4; EntEnabled = $true; EntOrder = 0; InteractOrder = 0; triggerType = 0; Collider = [pscustomobject]@{ X = $StartX - 8; Y = $StartY - 8; Width = 16; Height = 16 } }
    )
}
$map.Entities = @($entityLayer)

$obstacles = [object[]]::new($MapWidth * $TexSize)
for ($x = 0; $x -lt $obstacles.Count; $x++) {
    $column = [object[]]::new($MapHeight * $TexSize)
    for ($y = 0; $y -lt $column.Count; $y++) {
        $column[$y] = [pscustomobject][ordered]@{
            Bounds = [pscustomobject][ordered]@{ X = $x * 8; Y = $y * 8; Width = 8; Height = 8 }
            Tags = 1
        }
    }
    $obstacles[$x] = $column
}
$map.obstacles = $obstacles

$baseLayer = New-MapLayer 'abyss_base' 0
$darkLayer = $darkness.Object.Layers[0]
$visualLayers = @{}
foreach ($route in $main) {
    $source = Read-Json (Join-Path $groundDirectory ($route.visualSource + '.rsground'))
    if ([int]$source.Object.TexSize -ne $TexSize) { throw "Visual source '$($route.visualSource)' has an incompatible tile size." }
    $visualLayers[$route.id] = $source.Object.Layers[0]
}

# Paint one broad cliff wall.  Its right edge leaves a narrow, empty vertical
# slice for the Abyss while the route remains wide enough to read like a PMD
# world map instead of a stack of isolated platforms.
for ($y = 0; $y -lt $MapHeight; $y++) {
    $routeIndex = [Math]::Max(0, [Math]::Min($main.Count - 1,
        [Math]::Round(($y - 6) / 4.58)))
    $route = $main[$routeIndex]
    $sourceLayer = $visualLayers[$route.id]
    $sourceWidth = @($sourceLayer.Tiles).Count
    $sourceHeight = @($sourceLayer.Tiles[0]).Count
    $suggestedEdge = [Math]::Round(([int]$MainX[$routeIndex] / $TilePixels)) + 8
    $landColumns = [Math]::Max($MinimumLandColumns,
        [Math]::Min($MaximumLandColumns, $suggestedEdge))
    for ($x = 0; $x -lt $landColumns; $x++) {
        $candidate = $sourceLayer.Tiles[$x % $sourceWidth][$y % $sourceHeight]
        if (@($candidate.Layers).Count -eq 0) {
            $candidate = $darkLayer.Tiles[$x % @($darkLayer.Tiles).Count][$y % @($darkLayer.Tiles[0]).Count]
        }
        $baseLayer.Tiles[$x][$y] = Copy-Value $candidate
    }
}
for ($index = 0; $index -lt $main.Count; $index++) {
    $placement = Get-Placement $main[$index]
    Copy-Crop $darkLayer $baseLayer $placement.CropX $placement.CropY
}
$spineTile = Copy-Value $darkLayer.Tiles[[Math]::Floor(@($darkLayer.Tiles).Count / 2)][[Math]::Floor(@($darkLayer.Tiles[0]).Count / 2)]
$spinePoints = @([pscustomobject]@{ X = [Math]::Round($StartX / $TilePixels); Y = [Math]::Round($StartY / $TilePixels) })
for ($order = 1; $order -le $main.Count; $order++) {
    $spinePoints += [pscustomobject]@{
        X = [Math]::Round(([int]$MainX[$order - 1]) / $TilePixels)
        Y = [Math]::Round((144 + (($order - 1) * 110)) / $TilePixels)
    }
}
for ($index = 1; $index -lt $spinePoints.Count; $index++) {
    $from = $spinePoints[$index - 1]
    $to = $spinePoints[$index]
    $steps = [Math]::Max([Math]::Abs($to.X - $from.X), [Math]::Abs($to.Y - $from.Y))
    for ($step = 0; $step -le $steps; $step++) {
        $ratio = if ($steps -eq 0) { 0 } else { $step / $steps }
        $x = [Math]::Round($from.X + (($to.X - $from.X) * $ratio))
        $y = [Math]::Round($from.Y + (($to.Y - $from.Y) * $ratio))
        if ($x -ge 0 -and $x -lt $MapWidth -and $y -ge 0 -and $y -lt $MapHeight) {
            $baseLayer.Tiles[$x][$y] = Copy-Value $spineTile
        }
    }
}
$layers = @($baseLayer)
$placements = @{}

for ($index = 0; $index -lt $main.Count; $index++) {
    $route = $main[$index]
    $placement = Get-Placement $route
    $placements[$route.id] = $placement
    $source = Read-Json (Join-Path $groundDirectory ($route.visualSource + '.rsground'))
    if ([int]$source.Object.TexSize -ne $TexSize) { throw "Visual source '$($route.visualSource)' has an incompatible tile size." }
    $layer = New-MapLayer ('abyss_main_{0:d2}' -f ($index + 1)) ($layers.Count)
    Copy-Crop $source.Object.Layers[0] $layer $placement.CropX $placement.CropY
    $layers += $layer
}
for ($index = 0; $index -lt $secret.Count; $index++) {
    $route = $secret[$index]
    $placement = Get-Placement $route
    $placements[$route.id] = $placement
    $source = Read-Json (Join-Path $groundDirectory ($route.visualSource + '.rsground'))
    if ([int]$source.Object.TexSize -ne $TexSize) { throw "Visual source '$($route.visualSource)' has an incompatible tile size." }
    $layer = New-MapLayer ('abyss_secret_{0:d2}' -f ($index + 1)) ($layers.Count)
    Copy-Crop $source.Object.Layers[0] $layer $placement.CropX $placement.CropY
    $branchY = [Math]::Round($placement.CenterY / $TilePixels)
    $fromX = [Math]::Min(21, [Math]::Round($placement.CenterX / $TilePixels))
    $toX = [Math]::Max(21, [Math]::Round($placement.CenterX / $TilePixels))
    for ($x = $fromX; $x -le $toX; $x++) { $layer.Tiles[$x][$branchY] = Copy-Value $spineTile }
    $layers += $layer
}
$map.Layers = $layers
Write-Utf8NoBom ([IO.Path]::GetFullPath($OutputPath)) ($mapDocument | ConvertTo-Json -Depth 100 -Compress)

$lua = New-Object System.Collections.Generic.List[string]
$lua.Add('-- Generated by tools/New-AbyssRoute.ps1. Do not edit.')
$lua.Add('local catalog = { DUNGEONS = {}, SECRET_DUNGEONS = {} }')
$lua.Add("catalog.START = { X = $StartX, Y = $StartY }")
foreach ($kind in @('main', 'secret')) {
    $routes = if ($kind -eq 'main') { $main } else { $secret }
    $bucket = if ($kind -eq 'main') { 'DUNGEONS' } else { 'SECRET_DUNGEONS' }
    for ($index = 0; $index -lt $routes.Count; $index++) {
        $route = $routes[$index]
        $placement = $placements[$route.id]
        $rules = Get-Rules $route
        $path = New-TravelPath $route $placement
        $pathLua = (@($path | ForEach-Object { '{ X = ' + $_.X + ', Y = ' + $_.Y + ' }' }) -join ', ')
        $extras = @()
        if ($null -ne $route.bossLevel) { $extras += 'BossLevel = ' + [int]$route.bossLevel }
        if ($route.entryRules -ne 'native') { $extras += 'Derived = true' }
        if ($kind -eq 'main' -and [int]$route.order -eq 13) { $extras += 'Final = true' }
        if ($kind -eq 'secret') {
            $extras += 'Price = ' + [int]$route.price
            $extras += 'UnlockAfter = ' + [int]$route.afterOrder
        }
        $isChallenge = $rules.LevelCap -or $rules.TeamRestrict -or $rules.TeamSize -ge 0 -or
            $rules.MoneyRestrict -or $rules.BagRestrict -ge 0
        $extras += 'Challenge = ' + (ConvertTo-LuaBool $isChallenge)
        $layerName = if ($kind -eq 'main') { 'abyss_main_{0:d2}' -f ($index + 1) } else { 'abyss_secret_{0:d2}' -f ($index + 1) }
        $fields = @(
            "Id = '$($route.id)'", "SourceId = '$($route.source)'",
            "SourceHash = '$($route.sourceHash)'", "Level = $([int]$route.level)",
            "BossMap = '$($route.boss)'", "BossHash = '$($route.bossHash)'",
            "RouteKind = '$kind'", "Depth = $([int]$route.depth)",
            ('Rules = ' + (ConvertTo-LuaRules $rules))
        ) + $extras + @(
            "Map = { Layer = '$layerName', CameraX = $($placement.CameraX), CameraY = $($placement.CameraY), TargetX = $($placement.CenterX), TargetY = $($placement.CenterY), Path = { $pathLua } }"
        )
        $lua.Add("catalog.$bucket[#catalog.$bucket + 1] = { $($fields -join ', ') }")
    }
}
$lua.Add('return catalog')
Write-Utf8NoBom ([IO.Path]::GetFullPath($CatalogPath)) ($lua -join "`n")

if ($UpdateHubZone) {
    $hubZonePath = Join-Path $quest 'Data\Zone\eota_echohaven.json'
    $hubIndexPath = Join-Path $quest 'Data\Zone\index.idx'
    $hubZoneDocument = Read-Json $hubZonePath
    $hubIndexDocument = Read-Json $hubIndexPath
    $hubZoneDocument.Object.GroundMaps = @($hubZoneDocument.Object.GroundMaps | Where-Object { $_ -ne 'eota_abyss_route' }) + 'eota_abyss_route'
    $hubIndexDocument.Object.eota_echohaven.Grounds = @($hubIndexDocument.Object.eota_echohaven.Grounds | Where-Object { $_ -ne 'eota_abyss_route' }) + 'eota_abyss_route'
    Write-Utf8NoBom $hubZonePath ($hubZoneDocument | ConvertTo-Json -Depth 100)
    Write-Utf8NoBom $hubIndexPath ($hubIndexDocument | ConvertTo-Json -Depth 100)
}

[pscustomobject]@{
    Map = [IO.Path]::GetFullPath($OutputPath)
    Catalog = [IO.Path]::GetFullPath($CatalogPath)
    Routes = 19
    Width = $MapWidth
    Height = $MapHeight
    TexSize = $TexSize
}
