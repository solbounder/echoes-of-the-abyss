[CmdletBinding()]
param(
    [string]$SourceRoot = 'C:\src\pmd-eota\research\friend-area-download-952c244e79894bd78e2da5887fa73c60\mod\Friend_Area',
    [string]$QuestRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss')
)

$ErrorActionPreference = 'Stop'
$source = [IO.Path]::GetFullPath($SourceRoot)
$quest = [IO.Path]::GetFullPath($QuestRoot)
$sourceZone = Get-Content -LiteralPath (Join-Path $source 'Data\Zone\friend_area.json') -Raw | ConvertFrom-Json
$maps = @($sourceZone.Object.GroundMaps)
if ($maps.Count -ne 60 -or $maps[2] -cne 'friend_area_map') {
    throw 'Friend Area source map contract changed.'
}

function Get-AllowedBlock([string]$Text, [string]$Map) {
    $marker = 'local allowed_species ='
    $start = $Text.IndexOf($marker, [StringComparison]::Ordinal)
    if ($start -lt 0) { throw "Friend Area '$Map' has no species registry." }
    $open = $Text.IndexOf('{', $start)
    if ($open -lt 0) { throw "Friend Area '$Map' has an invalid species registry." }
    $depth = 0
    $close = -1
    for ($index = $open; $index -lt $Text.Length; $index++) {
        if ($Text[$index] -eq '{') { $depth++ }
        elseif ($Text[$index] -eq '}') {
            $depth--
            if ($depth -eq 0) { $close = $index; break }
        }
    }
    if ($close -lt 0) { throw "Friend Area '$Map' has an unclosed species registry." }
    return [pscustomobject]@{
        Full = $Text.Substring($start, $close - $start + 1)
        Body = $Text.Substring($open + 1, $close - $open - 1)
    }
}

foreach ($relative in @('Data\Ground', 'Content\Music', 'Content\Object', 'Content\Tile', 'Content\BG')) {
    $from = Join-Path $source $relative
    $to = Join-Path $quest $relative
    New-Item -ItemType Directory -Force -Path $to | Out-Null
    Get-ChildItem -LiteralPath $from -Force | Copy-Item -Destination $to -Recurse -Force
}

$zone = $sourceZone
$zone.Version = '0.8.12.0'
$zone.Object.Name.DefaultText = 'Echohaven Friend Areas'
$zone.Object.Name.LocalTexts = [pscustomobject]@{ de = 'Partnerareale von Echohafen' }
$zone.Object.Comment = 'Native EOTA adaptation of Someoneelse Friend Area 1.1; used with permission.'
$zonePath = Join-Path $quest 'Data\Zone\eota_friend_area.json'
[IO.File]::WriteAllText($zonePath, ($zone | ConvertTo-Json -Depth 100),
    [Text.UTF8Encoding]::new($false))

$sourceIndex = Get-Content -LiteralPath (Join-Path $source 'Data\Zone\index.idx') -Raw | ConvertFrom-Json
$questIndexPath = Join-Path $quest 'Data\Zone\index.idx'
$questIndex = Get-Content -LiteralPath $questIndexPath -Raw | ConvertFrom-Json
$summary = $sourceIndex.Object.friend_area
$summary.Name.DefaultText = 'Echohaven Friend Areas'
$summary.Name.LocalTexts = [pscustomobject]@{ de = 'Partnerareale von Echohafen' }
$summary.Comment = 'Native EOTA adaptation of Someoneelse Friend Area 1.1; used with permission.'
$summary.SortOrder = 16
$questIndex.Object | Add-Member -NotePropertyName 'eota_friend_area' -NotePropertyValue $summary -Force
$orderedIndex = [ordered]@{ '$type' = $questIndex.Object.'$type' }
foreach ($name in @($questIndex.Object.PSObject.Properties.Name |
        Where-Object { $_ -cne '$type' } | Sort-Object -CaseSensitive)) {
    $orderedIndex[$name] = $questIndex.Object.PSObject.Properties[$name].Value
}
$questIndex.Object = [pscustomobject]$orderedIndex
[IO.File]::WriteAllText($questIndexPath,
    ($questIndex | ConvertTo-Json -Depth 100), [Text.UTF8Encoding]::new($false))

$sourceScripts = Join-Path $source 'Data\Script\friend_area\ground'
$targetScripts = Join-Path $quest 'Data\Script\echoes_of_the_abyss\ground'
$registry = New-Object Text.StringBuilder
[void]$registry.AppendLine('FriendAreas.AREAS = {')
for ($id = 3; $id -lt $maps.Count; $id++) {
    $map = [string]$maps[$id]
    $sourceScript = Join-Path $sourceScripts "$map\init.lua"
    $text = [IO.File]::ReadAllText($sourceScript)
    $block = Get-AllowedBlock $text $map
    [void]$registry.AppendLine("  ['$map'] = { Id = $id, Allowed = {")
    [void]$registry.Append($block.Body)
    [void]$registry.AppendLine()
    [void]$registry.AppendLine('  } },')

    $targetDirectory = Join-Path $targetScripts $map
    New-Item -ItemType Directory -Force -Path $targetDirectory | Out-Null
    $text = $text -replace "require 'friend_area.CustomMenu'", "local FriendAreas = require 'echoes_of_the_abyss.friend_areas'"
    $text = [regex]::Replace($text, '(?m)^\s*DEBUG\.EnableDbgCoro\(\).*\r?\n', '')
    $text = $text.Replace($block.Full, "local allowed_species = FriendAreas.Allowed('$map')")
    $text = $text.Replace('local assemblyCount = GAME:GetPlayerAssemblyCount()', "local residents = FriendAreas.Residents('$map')`r`n  local assemblyCount = #residents")
    $text = $text.Replace('local p = GAME:GetPlayerAssemblyMember(i)', 'local p = residents[i + 1]')
    if ($map -ceq 'darkness_ridge') {
        $text = $text.Replace('COMMON.CreateWalkArea("ASSEMBLY_24", 369, 119, 12, 12)', 'COMMON.CreateWalkArea("ASSEMBLY_25", 369, 119, 12, 12)')
    }
    $text = $text.Replace('COMMON.ShowAssemblyMenu(target)', 'FriendAreas.ShowResident(target)')
    $text = $text.Replace('COMMON.ShowDestinationMenu(dungeon_entrances, ground_entrances)', 'FriendAreas.ShowDestinationMenu(ground_entrances)')
    $text = $text.Replace("Zone='friend_area'", "Zone='eota_friend_area'")
    [IO.File]::WriteAllText((Join-Path $targetDirectory 'init.lua'), $text, [Text.UTF8Encoding]::new($false))
}
[void]$registry.AppendLine('}')

$hubSource = [IO.File]::ReadAllText((Join-Path $sourceScripts 'friend_area_map\init.lua'))
$hubSource = [regex]::Replace($hubSource, '(?m)^\s*DEBUG\.EnableDbgCoro\(\).*\r?\n', '')
$hubSource = $hubSource.Replace('COMMON.ShowDestinationMenu(dungeon_entrances, ground_entrances)', "require('echoes_of_the_abyss.friend_areas').ShowDestinationMenu(ground_entrances)")
$hubSource = $hubSource.Replace("Zone='friend_area'", "Zone='eota_friend_area'")
$hubSource = [regex]::Replace($hubSource, 'GAME:EnterGroundMap\("rescue_base_camp", "Out_3"\)', "GAME:EnterGroundMap('eota_echohaven', 'entrance', true)")
$hubTarget = Join-Path $targetScripts 'friend_area_map'
New-Item -ItemType Directory -Force -Path $hubTarget | Out-Null
[IO.File]::WriteAllText((Join-Path $hubTarget 'init.lua'), $hubSource, [Text.UTF8Encoding]::new($false))

$modulePath = Join-Path $quest 'Data\Script\echoes_of_the_abyss\friend_areas.lua'
$module = [IO.File]::ReadAllText($modulePath)
$replacement = "-- BEGIN GENERATED FRIEND AREA REGISTRY`r`n$registry-- END GENERATED FRIEND AREA REGISTRY"
$module = [regex]::Replace($module, '(?s)-- BEGIN GENERATED FRIEND AREA REGISTRY.*?-- END GENERATED FRIEND AREA REGISTRY', $replacement)
[IO.File]::WriteAllText($modulePath, $module, [Text.UTF8Encoding]::new($false))

$zoneScript = Join-Path $quest 'Data\Script\echoes_of_the_abyss\zone\eota_friend_area\init.lua'
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $zoneScript) | Out-Null
[IO.File]::WriteAllText($zoneScript, @'
require 'origin.common'
local eota_friend_area = {}
function eota_friend_area.Init(zone) end
function eota_friend_area.EnterSegment(zone, rescuing, segment_id, map_id) end
function eota_friend_area.ExitSegment(zone, result, rescue, segment_id, map_id) end
function eota_friend_area.Rescued(zone, name, mail) end
return eota_friend_area
'@, [Text.UTF8Encoding]::new($false))

[pscustomobject]@{ Maps = $maps.Count; Habitats = $maps.Count - 3; Passed = $true }
