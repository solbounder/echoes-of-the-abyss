[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$quest = Join-Path $root 'quest\Echoes_of_the_Abyss'
$scriptRoot = Join-Path $quest 'Data\Script\echoes_of_the_abyss'
$tileRoot = Join-Path $quest 'Data\Tile'
$tileSources = @(
    'stairs_go_up', 'stairs_go_down',
    'stairs_secret_up', 'stairs_secret_down',
    'stairs_exit_up', 'stairs_exit_down',
    'stairs_back_up', 'stairs_back_down'
)

[xml]$en = Get-Content -Raw (Join-Path $quest 'Strings\strings.resx')
[xml]$de = Get-Content -Raw (Join-Path $quest 'Strings\strings.de.resx')
$requiredStrings = @(
    'DLG_EOTA_MISSION_STAIR_WARNING', 'MENU_EOTA_SPECIAL_TITLE',
    'MENU_EOTA_SPECIAL_MEMBER', 'MENU_EOTA_SPECIAL_NONE',
    'EOTA_SKILL_BRAWL', 'EOTA_SKILL_STEAMROLL',
    'EOTA_SKILL_XP_BOOST', 'MSG_EOTA_GUMMI_STAT',
    'MSG_EOTA_GUMMI_SKILL_LEARNED'
)
foreach ($document in @($en, $de)) {
    $names = @($document.root.data | ForEach-Object { [string]$_.name })
    foreach ($key in $requiredStrings) {
        if ($key -notin $names) { throw "Missing localized playtest key '$key'." }
    }
}

$index = (Get-Content -Raw (Join-Path $tileRoot 'index.idx') |
    ConvertFrom-Json).Object
foreach ($source in $tileSources) {
    $id = 'eota_mission_' + $source
    $path = Join-Path $tileRoot ($id + '.json')
    if (-not (Test-Path -LiteralPath $path) -or
        $null -eq $index.PSObject.Properties[$id]) {
        throw "Mission stair clone '$id' is missing."
    }
    $tile = (Get-Content -Raw $path | ConvertFrom-Json).Object
    $events = @($tile.InteractWithTiles)
    if ($events.Count -lt 4 -or
        [int]$events[0].Key.str[0] -ne -1 -or
        $events[0].Value.Script -cne 'EotaMissionStairGuard' -or
        @($events | Where-Object {
            $_.Value.'$type' -like '*AskIfDangerEvent*'
        }).Count -ne 1 -or
        @($events | Where-Object {
            $_.Value.'$type' -like '*NextFloorEvent*'
        }).Count -ne 1 -or
        @($events | Where-Object {
            $_.Value.'$type' -like '*SwitchMapEvent*'
        }).Count -ne 1) {
        throw "Mission stair clone '$id' does not preserve native events."
    }
}

$combat = Get-Content -Raw (Join-Path $scriptRoot 'combat_rules.lua')
$skills = Get-Content -Raw (Join-Path $scriptRoot 'special_skills.lua')
$skillEffects = Get-Content -Raw (Join-Path $scriptRoot 'special_skill_effects.lua')
$battle = Get-Content -Raw (Join-Path $scriptRoot 'event_battle.lua')
$single = Get-Content -Raw (Join-Path $scriptRoot 'event_single.lua')
$mapgen = Get-Content -Raw (Join-Path $scriptRoot 'event_mapgen.lua')
$facilities = Get-Content -Raw (Join-Path $scriptRoot 'facilities.lua')
$guard = Get-Content -Raw (Join-Path $scriptRoot 'mission_guard.lua')
$events = Get-Content -Raw (Join-Path $scriptRoot 'mission_events.lua')
$service = Get-Content -Raw (Join-Path $scriptRoot 'services\run_service\init.lua')
$iqMenu = Get-Content -Raw (Join-Path $scriptRoot 'services\iq_menu\init.lua')
foreach ($marker in @('NontraitorEvent', 'GapProberEvent',
        'BattleActionType.Throw', 'BasePowerState',
        'alignments & (~friend)', 'luanet.ctype(BasePowerStateType)',
        'context.User.MemberTeam ~= _DUNGEON.ActiveTeam')) {
    if ($combat.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Friendly-fire rule is missing '$marker'."
    }
}
foreach ($marker in @('gummi_rainbow', 'gummi_dx',
        'RAINBOW_SKILL_CHANCE = 20', 'LARGE_STAT_CHANCE = 20',
        'SpecialSkills.Learn', 'SpecialSkills.Equip')) {
    if ($skills.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Special Skill core is missing '$marker'."
    }
}
foreach ($marker in @('EotaRoomIndexState', 'EotaSteamrollState',
        'context.Data.HitRate = -1', 'BattleActionType.Throw',
        'notorious_restoration', 'small_stomach')) {
    if ($battle.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Special Skill battle integration is missing '$marker'."
    }
}
foreach ($marker in @('EotaTagSpecialSkillRooms',
        'RoomPlan:GetRoomPlan', 'EotaSpawnFoodFinderApple')) {
    if ($mapgen.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Special Skill map generation is missing '$marker'."
    }
}
foreach ($marker in @('Effects.EnsureRoomTags(map)',
        'OnTurnStarts', 'OnTurnEnds', 'OnWalks')) {
    if ($skillEffects.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Special Skill aura integration is missing '$marker'."
    }
}
if ($single.IndexOf(
        'SpecialSkills.IsActiveMember(character, _DUNGEON)',
        [StringComparison]::Ordinal) -lt 0) {
    throw 'Turn-end Special Skill auras do not include active guests.'
}
foreach ($marker in @('GetPlayerStorageItemCount', 'take_gummi',
        'SpecialSkills.Feed', 'SpecialSkills.Equip')) {
    if ($facilities.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Spinda Cafe Special Skill integration is missing '$marker'."
    }
}
foreach ($marker in @('MissionGuard.TILES', 'effect.ID = replacement',
        'Missions.AcceptedAt')) {
    if ($guard.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Mission guard is missing '$marker'."
    }
}
foreach ($marker in @('EotaMissionStairGuard', 'context.CancelState.Cancel = true',
        'context.TurnCancel.Cancel = true',
        'Missions.PostCompletionPreference()')) {
    if ($events.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Mission event flow is missing '$marker'."
    }
}
foreach ($marker in @('CombatRules.Attach(args[1])',
        'SpecialSkillEffects.Attach(args[1])',
        'MissionGuard.Attach(args[1])')) {
    if ($service.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Dungeon map integration is missing '$marker'."
    }
}
if ($iqMenu.IndexOf('GAME:QueueLeaderEvent(function()', [StringComparison]::Ordinal) -lt 0 -or
    $iqMenu.IndexOf('TASK:BranchCoroutine', [StringComparison]::Ordinal) -ge 0) {
    throw 'IQ menu does not use the serialized leader-event path.'
}
$iqInjection = [regex]::Match($iqMenu,
    '(?s)function IQMenuService:OnAddMenu\(menu\)(.*?)\r?\nend').Groups[1].Value
if ($iqInjection.IndexOf('menu:InitMenu()', [StringComparison]::Ordinal) -lt 0 -or
    $iqInjection.IndexOf('SetupTitleAndSummary', [StringComparison]::Ordinal) -ge 0) {
    throw 'IQ Others-menu injection must reinitialize OthersMenu without calling a MainMenu-only method.'
}

[pscustomobject]@{
    GuardTiles = $tileSources.Count
    Locales = 2
    Passed = $true
}
