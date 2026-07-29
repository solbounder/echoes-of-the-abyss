[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$quest = Join-Path $root 'quest\Echoes_of_the_Abyss'
$scripts = Join-Path $quest 'Data\Script\echoes_of_the_abyss'
$patch = Get-Content -Raw (Join-Path $root `
    'patches\rogueessence\0012-feat-support-EOTA-special-skill-runtime-contracts.patch')

foreach ($marker in @(
    'class EotaRoomIndexState : TileState',
    'class EotaSteamrollState : SkillState',
    'PMDC.Dungeon.AbsorbElementEvent',
    'PMDC.Dungeon.TypeImmuneEvent',
    'GameEventPriority.EventCause.Intrinsic',
    'effectiveness == 0 || effectiveness == 3',
    'loaded is MainProgress loadedMain',
    'save is MainProgress mainSave',
    'loadedMain.CharsToStore',
    'mainSave.CharsToStore',
    'return 3;'
)) {
    if ($patch.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Special Skill engine patch is missing '$marker'."
    }
}
if ($patch.IndexOf('WonderGuardEvent', [StringComparison]::Ordinal) -ge 0) {
    throw 'Steamroll must not bypass Wonder Guard.'
}

$battle = Get-Content -Raw (Join-Path $scripts 'event_battle.lua')
foreach ($marker in @(
    'context.Data.HitRate = -1',
    'context.Data.SkillStates:Set(SteamrollStateType())',
    'EotaRoomIndexState',
    'restore_pp_pouch(context)',
    'BattleActionType.Throw'
)) {
    if ($battle.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Special Skill battle script is missing '$marker'."
    }
}
if ($battle.IndexOf('context.Data.Element = _DATA.DefaultElement',
        [StringComparison]::Ordinal) -ge 0) {
    throw 'Steamroll reintroduced the unsafe typeless-element rewrite.'
}

$single = Get-Content -Raw (Join-Path $scripts 'event_single.lua')
foreach ($marker in @(
    'runtime.FastingBracket = true',
    'character.Fullness = math.max(1',
    'character.HP = before_hp',
    'character.Fullness = 0'
)) {
    if ($single.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Notorious Fasting bracket is missing '$marker'."
    }
}

$state = Get-Content -Raw (Join-Path $scripts 'state.lua')
foreach ($marker in @(
    'State.SCHEMA_VERSION = 10',
    "State = 'pending'",
    'reconcile_special_skill_save_objects',
    '_DATA.Save.CharsToStore',
    'function State.ReconcileSpecialSkills(require_complete)'
)) {
    if ($state.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Special Skill migration is missing '$marker'."
    }
}

$campaignZones = @(Get-ChildItem (Join-Path $quest 'Data\Zone') `
    -File -Filter 'eota_*.json' | Where-Object {
        $_.BaseName -notin @('eota_echohaven', 'eota_friend_area')
    })
foreach ($zone in $campaignZones) {
    $json = Get-Content -Raw $zone.FullName
    if ($json.IndexOf('EotaTagSpecialSkillRooms',
            [StringComparison]::Ordinal) -lt 0) {
        throw "Campaign zone '$($zone.Name)' lacks the Brawl room hook."
    }
    if ($json -match '"(?:ID|Value)"\s*:\s*"gummi_(?!rainbow|dx)[a-z_]+"') {
        throw "Campaign zone '$($zone.Name)' still contains a legacy Gummi."
    }
}

$legacyGummiPattern =
    "'gummi_(?:black|blue|brown|clear|foul|gold|grass|gray|green|" +
    "magenta|orange|pink|purple|red|royal|silver|sky|white|wonder|yellow)'"
$productionScripts = @(Get-ChildItem $scripts -Recurse -File -Filter '*.lua' |
    Where-Object { $_.Name -cne 'state.lua' })
foreach ($script in $productionScripts) {
    if ((Get-Content -Raw $script.FullName) -match $legacyGummiPattern) {
        throw "Production script '$($script.FullName)' still emits a legacy Gummi."
    }
}

$missions = Get-Content -Raw (Join-Path $scripts 'missions.lua')
if ($missions -notmatch "NORMAL_ITEMS\s*=\s*\{[\s\S]*'gummi_rainbow'" -or
    $missions -notmatch "EXTREME_ITEMS\s*=\s*\{[\s\S]*'gummi_dx'") {
    throw 'Mission reward pools do not expose Rainbow/DX Gummis.'
}

[pscustomobject]@{
    EngineMarkers = 10
    CampaignZones = $campaignZones.Count
    Schema = 10
    Passed = $true
}
