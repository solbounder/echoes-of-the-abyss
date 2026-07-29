[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot `
    'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$groundRoot = Join-Path $scriptRoot 'ground\eota_echohaven'
$teamHouseSource = Get-Content -LiteralPath (Join-Path $scriptRoot 'team_house.lua') -Raw
$townSource = Get-Content -LiteralPath (Join-Path $scriptRoot 'town_hub.lua') -Raw
$groundSource = Get-Content -LiteralPath (Join-Path $scriptRoot 'ground_generator.lua') -Raw
$groundInitSource = Get-Content -LiteralPath (Join-Path $groundRoot 'init.lua') -Raw
$physicalProbeSource = Get-Content -LiteralPath `
    (Join-Path $scriptRoot 'hub_physical_probe.lua') -Raw
$debugSource = Get-Content -LiteralPath (Join-Path $scriptRoot 'debug.lua') -Raw
$teamSource = Get-Content -LiteralPath (Join-Path $scriptRoot 'team.lua') -Raw
$introSource = Get-Content -LiteralPath (Join-Path $scriptRoot 'intro.lua') -Raw
$populationSource = Get-Content -LiteralPath (Join-Path $scriptRoot 'population.lua') -Raw
$populationDialogueSource = Get-Content -LiteralPath `
    (Join-Path $scriptRoot 'population_dialogue.lua') -Raw
$facilityMenuSource = Get-Content -LiteralPath `
    (Join-Path $scriptRoot 'facility_upgrade_menu.lua') -Raw

foreach ($needle in @(
    "Team.STARTERS = { 'phantump', 'numel', 'wimpod' }",
    "MonsterID('phantump', 0, 'normal', Gender.Unknown)",
    "MonsterID('numel', 0, 'normal', Gender.Unknown)",
    "MonsterID('wimpod', 0, 'normal', Gender.Unknown)",
    "' level=' .. tostring(Team.START_LEVEL) .. ' active=1 assembly=0'")) {
    $source = if ($needle.StartsWith('MonsterID')) { $introSource } else { $teamSource }
    if ($source.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Solo starter-selection contract is missing '$needle'."
    }
}
foreach ($forbidden in @('starter_materialized', 'if character ~= selected then')) {
    if ($teamSource.IndexOf($forbidden, [StringComparison]::Ordinal) -ge 0) {
        throw "Solo starter selection still contains reserve materialization '$forbidden'."
    }
}

if ($groundSource.IndexOf('frame_time >= 1', [StringComparison]::Ordinal) -lt 0 -or
    $groundSource -match 'ObjAnimData\(anim, frame\)') {
    throw 'Echohaven generator permits a zero-duration GroundObject animation.'
}
foreach ($needle in @(
    'GroundGenerator.SOURCE_WIDTH = 114', 'GroundGenerator.WIDTH = 138',
    'GroundGenerator.HEIGHT = 96', 'extend_east_wing(map)',
    'GroundGenerator.TEX_SIZE = 1',
    '100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140',
    'SerializerType.DeserializeData(stream)',
    'character.TriggerType = trigger or TriggerType.None')) {
    if ($groundSource.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Sanitized Base Town generator is missing '$needle'."
    }
}

foreach ($needle in @(
    "local Dialogue = require 'echoes_of_the_abyss.dialogue'",
    "Dialogue.SetSpeaker('chatot', 'welcome')",
    'local changed = Team.OpenAssembly()'
)) {
    if ($teamHouseSource.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Production Team House contract is missing '$needle'."
    }
}
if ($teamHouseSource.IndexOf('_DIAG.DevMode', [StringComparison]::Ordinal) -ge 0 -or
    $teamHouseSource.IndexOf('UnderConstruction', [StringComparison]::Ordinal) -ge 0) {
    throw 'The production Team House is still developer-gated or marked unfinished.'
}

$resourceKeys = @(
    'TeamHouse_Welcome', 'TeamHouse_Size_Title', 'TeamHouse_Size_One',
    'TeamHouse_Size_Many', 'TeamHouse_Leader_Title', 'TeamHouse_Member_Title',
    'TeamHouse_Confirm', 'TeamHouse_Saved',
    'Xatu_Menu_Title', 'Xatu_Menu_Recruit', 'Xatu_Menu_Explain',
    'Xatu_Menu_TownGuide', 'Xatu_Menu_ReplayIntro',
    'Xatu_Recruitment_Welcome', 'Xatu_Recruitment_Explanation',
    'Xatu_Recruitment_Affinity_Short', 'Xatu_Recruitment_Guarantee',
    'Kecleon_Welcome',
    'Timburr_Tier0', 'Timburr_Tier1', 'Timburr_Tier2',
    'Plot_Bank', 'Plot_Storage', 'Plot_Training', 'Town_Sign_Text',
    'Recruitment_Menu_Draw', 'Recruitment_Menu_Odds', 'Recruitment_Status',
    'Recruitment_Pity_Ready', 'Recruitment_Pity_Progress',
    'Recruitment_Pity_Exhausted', 'Recruitment_Affinity_Entry',
    'Recruitment_Affinity_None', 'Recruitment_Confirm',
    'Recruitment_Insufficient', 'Shop_MenuTitle', 'Shop_Buy', 'Shop_Sell',
    'Shop_Refresh', 'Shop_Explain', 'Shop_Exit', 'Shop_StockEmpty',
    'Shop_InsufficientFunds', 'Shop_BagFull', 'Shop_BuyConfirm',
    'Shop_BuyComplete', 'Shop_BagEmpty', 'Shop_SellConfirm',
    'Shop_SellComplete', 'Shop_RefreshConfirm', 'Shop_RefreshComplete',
    'Shop_Goodbye', 'Shop_Explain_Stock', 'Shop_Explain_Refresh',
    'Shop_Explain_Reset', 'Town_Upgrade_Confirm',
    'Town_Upgrade_Tier1', 'Town_Upgrade_Tier2', 'Town_Upgrade_Max',
    'Facility_Bank_Welcome', 'Facility_Storage_Welcome',
    'Facility_Training_Welcome', 'Training_Choose_Member',
    'Training_Choose_Move', 'Training_Replace', 'Training_Learned',
    'Training_Forgotten', 'Training_No_Eligible',
    'Facility_Audino_Welcome', 'Audino_Next_Level', 'Audino_Max_Level',
    'Facility_Cafe_Welcome', 'Cafe_No_Food',
    'Cafe_Choose_Food', 'Cafe_Choose_Member', 'Cafe_Complete',
    'Expedition_Menu_Title', 'Expedition_List_Entry',
    'Expedition_Completed_Tag', 'Expedition_Confirm',
    'TownGuide_Onboarding_Prompt', 'Speaker_Chatot', 'Speaker_Audino',
    'Speaker_Spinda', 'Speaker_Bidoof', 'Timburr_Menu_Title', 'Timburr_Status',
    'Town_Rank_1', 'Town_Rank_2', 'Town_Rank_3', 'Town_Rank_4', 'Town_Rank_5',
    'Plot_Audino', 'Plot_Cafe', 'Bidoof_Welcome', 'Bidoof_Menu_Title',
    'Bidoof_Menu_Upgrade', 'Bidoof_Menu_Explain', 'Bidoof_Capacity_Slots',
    'Bidoof_Capacity_Unlimited', 'Bidoof_Explain_Outcome',
    'Bidoof_Explain_Selection', 'Bidoof_Upgrade_Confirm',
    'Bidoof_Upgrade_Queued', 'Bidoof_Upgrade_Max',
    'Bidoof_Upgrade_Token_Required', 'Facility_Name_Bibarel',
    'Speaker_Noctowl', 'Archive_Welcome', 'Archive_Menu_Title',
    'Speaker_Klefki', 'Appraisal_Welcome', 'Appraisal_Choose',
    'Speaker_Kirlia', 'Evolution_Welcome', 'Evolution_Choose',
    'Facility_Name_Noctowl', 'Facility_Name_Klefki', 'Facility_Name_Kirlia',
    'Speaker_Croagunk', 'Croagunk_Welcome', 'Croagunk_Confirm',
    'Speaker_Combee', 'Combee_Welcome', 'Combee_Confirm',
    'Speaker_Porygon2', 'Porygon2_Welcome', 'Porygon2_Confirm',
    'Speaker_Makuhita', 'Makuhita_Welcome', 'Makuhita_Confirm',
    'Facility_Name_Croagunk', 'Facility_Name_Combee',
    'Facility_Name_Porygon2', 'Facility_Name_Makuhita',
    'Team_Release_Reward', 'Team_Search', 'Team_Search_Clear',
    'Team_Favorites_Only', 'Team_Show_All', 'Team_Search_Title'
)
foreach ($resource in @('strings.resx', 'strings.de.resx')) {
    $resourcePath = Join-Path $groundRoot $resource
    [xml]$document = [IO.File]::ReadAllText($resourcePath, [Text.Encoding]::UTF8)
    foreach ($key in $resourceKeys) {
        $node = $document.SelectSingleNode("/root/data[@name='$key']/value")
        if ($null -eq $node -or [string]::IsNullOrWhiteSpace($node.InnerText)) {
            throw "Echohaven resource '$key' is missing from '$resource'."
        }
    }
}

$actions = @(
  'Abyss_Gate', 'Team_House_Entrance', 'Post_Office',
  'Kecleon_Stall', 'Recruitment_Focus',
  'Timburr_Site', 'Bank_Service', 'Storage_Service', 'Training_Service',
  'Audino_Service', 'Cafe_Service', 'Bidoof_Service', 'Noctowl_Service',
  'Klefki_Service', 'Kirlia_Service', 'Croagunk_Service', 'Combee_Service',
  'Porygon2_Service', 'Makuhita_Service'
)
$touchObjects = @('West_Expedition_Exit', 'North_Expedition_Exit',
    'East_Expedition_Exit')
$passiveObjects = @(
    'EOTA_Hub_Layout_V10', 'Stump_Table_West', 'Stump_Table_East',
    'Bidoof_Table', 'Bidoof_Supplies', 'Noctowl_Board', 'Klefki_Chest')
$characters = @('Xatu', 'Kecleon', 'Timburr', 'Duskull', 'Kangaskhan', 'Electivire',
    'Chatot', 'Audino', 'Spinda', 'Bidoof', 'Noctowl', 'Klefki', 'Kirlia',
    'Croagunk', 'Combee', 'Porygon2', 'Makuhita',
    'Visitor_Sentret', 'Visitor_Rattata', 'Visitor_Zigzagoon',
    'Builder_Machop', 'Builder_Geodude', 'Builder_Diglett',
    'Garden_Budew', 'Garden_Bellossom', 'Garden_Sunflora',
    'Resident_Marill', 'Resident_Skitty', 'Resident_Togetic', 'Dusknoir', 'Celebi')
$characterActions = @(
    'Chatot', 'Visitor_Sentret', 'Visitor_Rattata', 'Visitor_Zigzagoon',
    'Builder_Machop', 'Builder_Geodude', 'Builder_Diglett',
    'Garden_Budew', 'Garden_Bellossom', 'Garden_Sunflora',
    'Resident_Marill', 'Resident_Skitty', 'Resident_Togetic', 'Dusknoir', 'Celebi')
foreach ($entity in $actions + $touchObjects + $passiveObjects + $characters) {
    if ($groundSource.IndexOf("'$entity'", [StringComparison]::Ordinal) -lt 0) {
        throw "Echohaven generator is missing entity '$entity'."
    }
}
$handlerMatches = [regex]::Matches($groundInitSource,
    '(?m)^function eota_echohaven\.([A-Za-z0-9_]+)_Action\(')
$handlers = @($handlerMatches | ForEach-Object { $_.Groups[1].Value })
if ($handlers.Count -ne 34 -or
    @(Compare-Object -ReferenceObject ($actions + $characterActions) `
        -DifferenceObject $handlers).Count -ne 0) {
    throw "Echohaven must expose exactly 34 object and character actions; got $($handlers -join ',')."
}
$touchMatches = [regex]::Matches($groundInitSource,
    '(?m)^function eota_echohaven\.([A-Za-z0-9_]+)_Touch\(')
$touchHandlers = @($touchMatches | ForEach-Object { $_.Groups[1].Value })
if ($touchHandlers.Count -ne 3 -or
    @(Compare-Object -ReferenceObject $touchObjects -DifferenceObject $touchHandlers).Count -ne 0) {
    throw "Echohaven must expose exactly three expedition Touch callbacks; got $($touchHandlers -join ',')."
}
foreach ($forbidden in @(
    'Bank_Plot_Action', 'Bank_Sign_Action', 'Duskull_Action',
    'Storage_Plot_Action', 'Storage_Sign_Action', 'Kangaskhan_Action',
    'Training_Plot_Action', 'Training_Sign_Action', 'Electivire_Action',
    'Xatu_Action', 'Kecleon_Action', 'Timburr_Action', 'Guide_Sign_Action',
    'Team_House_Action', 'Team_House_2_Action', 'Team_House_3_Action')) {
    if ($groundInitSource.IndexOf($forbidden, [StringComparison]::Ordinal) -ge 0) {
        throw "Echohaven still contains duplicate action '$forbidden'."
    }
}
if ($groundInitSource.IndexOf(
    "GAME:EnterGroundMap('eota_echohaven', 'entrance', true)",
    [StringComparison]::Ordinal) -lt 0 -or
    $groundInitSource.IndexOf(
    "GAME:EnterGroundMap('eota_echohaven', 'entrance', false)",
    [StringComparison]::Ordinal) -ge 0) {
    throw 'Legacy Echohaven layout reload must preserve the current music.'
}
foreach ($needle in @(
    "Campaign.IsCompleted('eota_bramble_woods')",
    "GROUND:Hide('Dusknoir')",
    "GROUND:Unhide('Dusknoir')")) {
    if ($groundInitSource.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Dusknoir progression visibility is missing '$needle'."
    }
}
foreach ($action in $actions) {
    if ($groundInitSource.IndexOf(
        "HubPhysicalProbe.Action('$action', obj, activator)",
        [StringComparison]::Ordinal) -lt 0) {
        throw "Physical acceptance bypass is missing from '$action'."
    }
}
foreach ($needle in @(
    'GroundSceneType.Instance:ProcessObjectInteract(focused)',
    'actions=19 callbacks=37', 'expedition_exits=3',
    'owners_without_callbacks=16', 'boundary_approaches=8',
    'actor=16x16 interaction=engine',
    'boundary_mode=runtime_collision_contract')) {
    if ($physicalProbeSource.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Physical acceptance contract is missing '$needle'."
    }
}

$previewMatch = [regex]::Match($debugSource,
    '(?s)function Debug\.PreviewTownRank\(rank\)(.*?)\nend')
if (-not $previewMatch.Success) {
    throw 'Dev-only non-persistent town visual preview is missing.'
}
$previewBody = $previewMatch.Groups[1].Value
foreach ($needle in @(
    'assert_dev_mode()', 'Facilities.ApplyVisualState(preview)',
    'Facilities.VerifyVisualState(map, preview)',
    'Population.ApplyVisualState(preview)',
    'Population.VerifyVisualState(map, preview)',
    'EOTA.Debug.PreviewMeta = preview', 'persisted=false')) {
    if ($previewBody.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Town visual preview is missing '$needle'."
    }
}
foreach ($needle in @(
    "Id = 'Curious', MinDevelopment = 2",
    "Id = 'Builders', MinDevelopment = 5",
    "Id = 'Garden', MinDevelopment = 9",
    "Id = 'Residents', MinDevelopment = 14",
    'function Population.ApplyVisualState(meta)',
    'function Population.VerifyVisualState(map, meta)')) {
    if ($populationSource.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Ambient population contract is missing '$needle'."
    }
}
foreach ($needle in @(
    'function PopulationDialogue.Talk(name, activator)',
    "name ~= 'Visitor_Sentret'", 'UI:BeginChoiceMenu',
    'Ambient_Sentret_Response_Stories')) {
    if ($populationDialogueSource.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Ambient dialogue contract is missing '$needle'."
    }
}
foreach ($needle in @(
    'function FacilityUpgradeMenu.Describe(id, meta)',
    'ScriptableMultiPageMenu', 'menu.SummaryMenus:Add(summary)',
    '0, 7, refuse, toggle_details, true',
    "MonsterID('timburr', 0, 'normal', Gender.Unknown)",
    'context.DetailPage = context.DetailPage == 1 and 2 or 1')) {
    if ($facilityMenuSource.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Facility upgrade menu contract is missing '$needle'."
    }
}
foreach ($forbidden in @('GroundSave', 'BackupMainSave')) {
    if ($previewBody.IndexOf($forbidden, [StringComparison]::Ordinal) -ge 0) {
        throw "Town visual preview mutates persistent state through '$forbidden'."
    }
}
if ([regex]::IsMatch($previewBody, '(?m)\bmeta\.FacilityLevels\.[A-Za-z0-9_]+\s*=(?!=)')) {
    throw 'Town visual preview assigns persistent facility levels.'
}
foreach ($key in @('ShowXatu', 'ShowKecleon', 'ShowTimburr', 'ShowPlot')) {
    if ($townSource.IndexOf("function TownHub.$key", [StringComparison]::Ordinal) -lt 0) {
        throw "Echohaven town adapter is missing '$key'."
    }
}
foreach ($needle in @(
    "function Facilities.ShowBidoof()",
    "Town.CanQueue('Bibarel', meta)",
    "Town.QueueConstruction('Bibarel')",
    "if id ~= 'Bibarel' then")) {
    $source = if ($needle -eq "if id ~= 'Bibarel' then") { $facilityMenuSource } else {
        Get-Content -LiteralPath (Join-Path $scriptRoot 'facilities.lua') -Raw
    }
    if ($source.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Bidoof recovery stand contract is missing '$needle'."
    }
}

[pscustomobject]@{
    Map = '46x32 gameplay fields (138x96 collision cells; 1104x768 px)'
    InteractiveObjects = $actions.Count
    ExpeditionExits = $touchObjects.Count
    PassiveObjects = $passiveObjects.Count
    GroundCharacters = $characters.Count
    LocalizedResources = $resourceKeys.Count
    Languages = 'en,de'
    TeamHouseDeveloperGated = $false
    AssemblyCapacity = 'native assembly; one to four from arbitrary owned roster'
    TieredFacilities = 'facility-level projection; construction queue is independent of layout'
    Passed = $true
}
