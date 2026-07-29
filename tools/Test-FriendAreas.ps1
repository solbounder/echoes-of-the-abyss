[CmdletBinding()]
param(
    [string]$QuestRoot
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($QuestRoot)) {
    $QuestRoot = Join-Path (Split-Path -Parent (Split-Path -Parent $PSCommandPath)) 'quest\Echoes_of_the_Abyss'
}
$quest = [IO.Path]::GetFullPath($QuestRoot)
$zonePath = Join-Path $quest 'Data\Zone\eota_friend_area.json'
$indexPath = Join-Path $quest 'Data\Zone\index.idx'
$modulePath = Join-Path $quest 'Data\Script\echoes_of_the_abyss\friend_areas.lua'
$hubPath = Join-Path $quest 'Data\Script\echoes_of_the_abyss\ground\eota_echohaven\init.lua'
$noticePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'docs\third-party\friend-areas.md'
foreach ($path in @($zonePath, $indexPath, $modulePath, $hubPath, $noticePath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Friend Area integration file is missing: $path"
    }
}

$zone = (Get-Content -LiteralPath $zonePath -Raw | ConvertFrom-Json).Object
$index = (Get-Content -LiteralPath $indexPath -Raw | ConvertFrom-Json).Object
$module = [IO.File]::ReadAllText($modulePath)
$hub = [IO.File]::ReadAllText($hubPath)
$maps = @($zone.GroundMaps)
if ($maps.Count -ne 60 -or $maps[2] -cne 'friend_area_map' -or
    $null -eq $index.eota_friend_area -or
    @($index.eota_friend_area.Grounds).Count -ne 60) {
    throw 'Friend Area zone/index contract is invalid.'
}

$habitats = @($maps | Select-Object -Skip 3)
foreach ($map in $maps) {
    if (-not (Test-Path -LiteralPath (Join-Path $quest "Data\Ground\$map.rsground"))) {
        throw "Friend Area ground asset is missing: $map"
    }
}
foreach ($map in $habitats) {
    $script = Join-Path $quest "Data\Script\echoes_of_the_abyss\ground\$map\init.lua"
    if (-not (Test-Path -LiteralPath $script)) {
        throw "Friend Area habitat script is missing: $map"
    }
    $text = [IO.File]::ReadAllText($script)
    if ($text -match 'DEBUG\.EnableDbgCoro|friend_area\.CustomMenu|ShowAssemblyMenu' -or
        $text -notmatch "FriendAreas\.Allowed\('$([regex]::Escape($map))'\)" -or
        $text -notmatch "FriendAreas\.Residents\('$([regex]::Escape($map))'\)" -or
        $text -match 'GetPlayerAssembly(?:Count|Member)' -or
        $text -notmatch 'FriendAreas\.ShowResident\(target\)') {
        throw "Friend Area habitat '$map' is not a native safe EOTA adaptation."
    }
    $walkIds = @([regex]::Matches($text, 'CreateWalkArea\("ASSEMBLY_(\d+)"') |
        ForEach-Object { [int]$_.Groups[1].Value })
    if ($walkIds.Count -gt 0) {
        $uniqueWalkIds = @($walkIds | Sort-Object -Unique)
        if ($uniqueWalkIds.Count -ne $walkIds.Count -or
            ($uniqueWalkIds -join ',') -cne ((1..($uniqueWalkIds[-1])) -join ',')) {
            throw "Friend Area habitat '$map' has duplicate or missing resident walk areas."
        }
    }
}

if ([regex]::Matches($module, "\['[a-z0-9_]+'\] = \{ Id = \d+, Allowed = \{").Count -ne 57 -or
    $module -notmatch 'function FriendAreas\.Residents\(name\)' -or
    $module -notmatch 'index ~= team\.LeaderIndex' -or
    $module -notmatch 'function FriendAreas\.IsInhabited\(name\)[\s\S]*Team\.GetRosterCharacters\(\)' -or
    $module -notmatch 'character\.BaseForm\.Form' -or
    $module -notmatch 'function FriendAreas\.ShowResident\(target\)' -or
    $module -notmatch 'SilentAddToTeam\(index\)' -or
    $module -notmatch 'SilentSendHome\(index\)' -or
    $module -match 'team\.Players:RemoveAt|team\.Assembly:Add' -or
    $module -match 'Release') {
    throw 'Friend Area roster filtering or safe resident menu contract is incomplete.'
}
if ($module -notmatch "GAME:EnterGroundMap\('friend_area_map', 'Enter_'" -or
    $module -notmatch "target\.Id == 2" -or
    $module -match 'function FriendAreas\.ShowDestinationMenu\(ground_entrances\)[\s\S]{0,1800}COMMON\.ShowDestinationMenu') {
    throw 'Friend Area atlas return does not use the safe same-zone ground-map switch.'
}
if ([regex]::Matches($hub, 'FriendAreas\.OpenInhabitedMenu\(\)').Count -ne 2 -or
    $hub -notmatch "East_Expedition_Exit_Touch[\s\S]*open_expedition_exit\('East_Expedition_Exit'" -or
    $hub -match "West_Expedition_Exit_Touch[\s\S]{0,180}open_expedition_exit" -or
    $hub -match "North_Expedition_Exit_Touch[\s\S]{0,180}open_expedition_exit") {
    throw 'Echohaven west/north Friend Area and east expedition routing is invalid.'
}
if ((Test-Path -LiteralPath (Join-Path $quest 'Data\Zone\guildmaster_island.json')) -or
    (Test-Path -LiteralPath (Join-Path $quest 'Data\Script\friend_area'))) {
    throw 'Standalone Friend Area/Origins overrides leaked into the Quest.'
}

[pscustomobject]@{
    Zone = 'eota_friend_area'
    Maps = $maps.Count
    Habitats = $habitats.Count
    InhabitedOnly = $true
    ResidentRelease = $false
    LicensedAttribution = $true
    Passed = $true
}
