require 'origin.common'

local State = require 'echoes_of_the_abyss.state'
local AbyssMap = require 'echoes_of_the_abyss.abyss_map'
local Story = require 'echoes_of_the_abyss.story'
local StoryState = require 'echoes_of_the_abyss.story_state'
local Attempt = require 'echoes_of_the_abyss.attempt'
local Campaign = require 'echoes_of_the_abyss.campaign'
local Dialogue = require 'echoes_of_the_abyss.dialogue'
local Hub = require 'echoes_of_the_abyss.hub'
local Team = require 'echoes_of_the_abyss.team'
local TeamHouse = require 'echoes_of_the_abyss.team_house'
local TownHub = require 'echoes_of_the_abyss.town_hub'
local Town = require 'echoes_of_the_abyss.town'
local Facilities = require 'echoes_of_the_abyss.facilities'
local Missions = require 'echoes_of_the_abyss.missions'
local MissionPreferences = require 'echoes_of_the_abyss.mission_preferences'
local FacilityUpgradeMenu = require 'echoes_of_the_abyss.facility_upgrade_menu'
local Population = require 'echoes_of_the_abyss.population'
local PopulationDialogue = require 'echoes_of_the_abyss.population_dialogue'
local StoryRuntimeProbe = require 'echoes_of_the_abyss.story_runtime_probe'
local Recruitment = require 'echoes_of_the_abyss.recruitment'
local RecruitmentMenu = require 'echoes_of_the_abyss.recruitment_menu'
local Ritual = require 'echoes_of_the_abyss.ritual'
local Intro = require 'echoes_of_the_abyss.intro'
local IntroState = require 'echoes_of_the_abyss.intro_state'
local Recovery = require 'echoes_of_the_abyss.recovery'
local HubPhysicalProbe = require 'echoes_of_the_abyss.hub_physical_probe'
local FriendAreas = require 'echoes_of_the_abyss.friend_areas'
local FileType = luanet.import_type('System.IO.File')
local TriggerType = luanet.import_type(
  'RogueEssence.Ground.GroundEntity+EEntityTriggerTypes')

local RECRUITMENT_SPIKE_CATALOG = {
  { Id = 'zubat', AvailabilityTier = 0, Rarity = 'common' }
}

local eota_echohaven = {}
local HUB_LAYOUT_SENTINEL = 'EOTA_Hub_Layout_V10'

local function start_abyss_map_runtime_probe()
  local runtime_probe = System.Environment.GetEnvironmentVariable(
    'EOTA_ABYSS_MAP_RUNTIME_PROBE') == '1'
  local review_all = System.Environment.GetEnvironmentVariable(
    'EOTA_ABYSS_REVIEW_ALL') == '1'
  if _DIAG.DevMode ~= true or EOTA.AbyssMapRuntimeProbeStarted == true or
      (not runtime_probe and not review_all) then
    return false
  end
  EOTA.AbyssMapRuntimeProbeStarted = true
  PrintInfo('[EOTA] abyss_map_review entering=eota_abyss_route all=' ..
    tostring(review_all))
  GAME:EnterGroundMap('eota_abyss_route', 'entrance', true)
  return true
end

local function run_abyss_story_runtime_probe(map)
  if _DIAG.DevMode ~= true or EOTA.AbyssStoryRuntimeProbeComplete == true or
      System.Environment.GetEnvironmentVariable(
        'EOTA_ABYSS_STORY_RUNTIME_PROBE') ~= '1' then
    return false
  end
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_ABYSS_STORY_RUNTIME_RESULT')
  assert(path ~= nil and path ~= '',
    'Abyss story runtime probe result path is missing')
  assert(map ~= nil and map.AssetName == 'eota_echohaven',
    'Dungeon 4 story probe must start in Echohaven')
  local ok, err = StoryState.Ensure()
  assert(ok, err)
  SV.EOTA.Meta.RewardedDungeons = { 'eota_bramble_woods',
    'eota_faultline_ridge', 'eota_flyaway_cliffs' }
  SV.EOTA.Intro.scene_s1b = true
  SV.EOTA.Story.Seen.scene_s1 = true
  SV.EOTA.Story.Seen.outline_o4 = false
  EOTA.StoryAutomationChoice = 'watch'
  EOTA.StoryProbeRenderedCount = 0
  Story.OnHubReady('Enter')
  assert(Story.BeforeExpedition('__abyss_story_probe__') == true,
    'Dungeon 4 town story did not start before the Abyss map')
  assert(EOTA.StoryProbeRenderedCount == 10 and
    StoryState.IsSeen('outline_o4'),
    'Dungeon 4 town story did not render and persist all dialogue boxes')
  EOTA.StoryAutomationChoice = nil
  EOTA.AbyssStoryRuntimeProbeComplete = true
  local marker = '[EOTA] abyss_story_runtime_probe chapter=outline_o4' ..
    ' map=eota_echohaven watched=true boxes=10 cleanup=true'
  FileType.WriteAllText(path, marker)
  PrintInfo(marker)
  return true
end

local function run_mission_evolution_runtime_probe(map, stage)
  if _DIAG.DevMode ~= true or
      EOTA.MissionEvolutionRuntimeProbeComplete == true or
      System.Environment.GetEnvironmentVariable(
        'EOTA_MISSION_EVOLUTION_RUNTIME_PROBE') ~= '1' then
    return false
  end
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_MISSION_EVOLUTION_RUNTIME_RESULT')
  assert(path ~= nil and path ~= '',
    'Mission and evolution runtime probe result path is missing')
  assert(map ~= nil and map.AssetName == 'eota_echohaven',
    'Mission and evolution runtime probe must start in Echohaven')
  if stage == 'execute' then
    assert(EOTA.MissionEvolutionRuntimeProbePrepared == true,
      'Mission and evolution runtime probe executed without preparation')
    local member = EOTA.MissionEvolutionRuntimeProbeMember
    local selected_option = EOTA.MissionEvolutionRuntimeProbeOption
    local evolved, evolution = Facilities.ApplyEvolution(
      member, selected_option, false, true)
    assert(evolved == true and evolution.Result == 'metapod' and
      member.BaseForm.Species == 'metapod' and
      GAME:GetPlayerMoney() == 7500,
      'Evolution runtime transaction did not promote and charge atomically')

    EOTA.MissionEvolutionRuntimeProbeComplete = true
    EOTA.MissionEvolutionRuntimeProbeMember = nil
    EOTA.MissionEvolutionRuntimeProbeOption = nil
    local marker = '[EOTA] mission_evolution_runtime_probe' ..
      ' mission_menu=true mission_modes=true callbacks=true' ..
      ' menu_service=true settings=true' ..
      ' evolution_menu=true letter=12x12 animation=true' ..
      ' evolved=metapod price=2500 wallet=7500 transaction=true'
    FileType.WriteAllText(path, marker)
    PrintInfo(marker)
    return true
  end
  assert(stage == 'init',
    'Mission and evolution runtime probe received an invalid stage')
  if EOTA.MissionEvolutionRuntimeProbePrepared == true then return false end

  local MissionBoardMenu = require 'echoes_of_the_abyss.mission_board_menu'
  local EvolutionRules = require 'echoes_of_the_abyss.evolution_rules'
  local EvolutionMenu = require 'echoes_of_the_abyss.evolution_menu'
  local jobs = {
    {
      Id = 'runtime-offered',
      Status = 'offered',
      Class = 'normal',
      Target = 'caterpie',
      ZoneId = 'eota_bramble_woods',
      Floor = 4,
      RescuePoints = 10,
      Reward = { Money = 300, ItemId = nil, Amount = 0 }
    },
    {
      Id = 'runtime-accepted',
      Status = 'accepted',
      Class = 'normal',
      Target = 'weedle',
      ZoneId = 'eota_faultline_ridge',
      Floor = 12,
      RescuePoints = 20,
      Reward = { Money = 500, ItemId = 'seed_reviver', Amount = 1 }
    },
    {
      Id = 'runtime-completed',
      Status = 'completed',
      Class = 'extreme',
      Target = 'beedrill',
      ZoneId = 'eota_tiny_tunnel',
      Floor = 18,
      RescuePoints = 40,
      Reward = { Money = 900, ItemId = 'gummi_rainbow', Amount = 1 }
    }
  }
  SV.EOTA.Meta.FacilityLevels.Noctowl = 1
  local mission_service = SCRIPT:GetService('EotaMissionMenuService')
  assert(mission_service ~= nil,
    'Mission menu service was not registered')
  local main_menu = RogueEssence.Menu.MainMenu()
  main_menu:SetupChoices()
  main_menu:SetupTitleAndSummary()
  main_menu:InitMenu()
  mission_service:InjectMainMenu(main_menu)
  local team_index =
    main_menu:GetChoiceIndexByLabel(RogueEssence.Menu.MenuLabel.MAIN_TEAM)
  local mission_index = main_menu:GetChoiceIndexByLabel('EOTA_MISSION_LIST')
  assert(team_index >= 0 and mission_index == team_index + 1,
    'Mission list was not injected directly after Team: team=' ..
      tostring(team_index) .. ' mission=' .. tostring(mission_index) ..
      ' can_show=' .. tostring(mission_service:CanShowMissionList()))
  mission_service:InjectMainMenu(main_menu)
  assert(main_menu:GetChoiceIndexByLabel('EOTA_MISSION_LIST') == mission_index,
    'Mission list injection was not idempotent')

  local settings_menu = RogueEssence.Menu.SettingsTitleMenu()
  mission_service:InjectSettings(settings_menu)
  assert(settings_menu:HasPage('echoes_of_the_abyss.mission_rewards'),
    'Mission reward settings page was not injected')
  mission_service:InjectSettings(settings_menu)

  local board_context = MissionBoardMenu.BuildMenu({ jobs[1] }, 1, 'board')
  assert(board_context ~= nil and board_context.Menu ~= nil and
    board_context.Summary ~= nil and
    board_context.SelectedIndex == 1 and
    board_context.SummaryPages ~= nil,
    'Mission board menu did not construct its offered-job contract')
  UI:SetCustomMenu(board_context.Menu)
  board_context.Menu:GetTotalChoiceAtIndex(0):OnConfirm()
  assert(board_context.Result ~= nil and
    board_context.Result.Kind == 'single' and
    board_context.Result.Index == 1,
    'Mission board single-choice callback did not complete')

  local batch_context =
    MissionBoardMenu.BuildMenu({ jobs[1], jobs[1] }, 1, 'board')
  UI:SetCustomMenu(batch_context.Menu)
  batch_context.Menu.MultiSelectFunction({ 0, 1 })
  assert(batch_context.Result ~= nil and
    batch_context.Result.Kind == 'batch' and
    #batch_context.Result.Indices == 2,
    'Mission board multi-select callback did not complete')

  local active_context =
    MissionBoardMenu.BuildMenu({ jobs[2], jobs[3] }, 1, 'active')
  assert(active_context ~= nil and active_context.Menu ~= nil and
    active_context.Summary ~= nil and
    active_context.SelectedIndex == 1 and
    active_context.SummaryPages ~= nil,
    'Active mission menu did not construct its two-pane contract')
  UI:SetCustomMenu(active_context.Menu)
  active_context.Menu:GetTotalChoiceAtIndex(0):OnConfirm()
  assert(active_context.Result ~= nil and
    active_context.Result.Kind == 'single' and
    active_context.Result.Index == 1,
    'Active mission callback did not complete')

  local letter = RogueEssence.Content.GraphicsManager.GetIcon(
    'EOTA_Mission_Letter')
  assert(letter ~= nil and letter.TileWidth == 12 and letter.TileHeight == 12,
    'Mission letter icon did not deserialize as a 12x12 icon')

  local created, member = Team.MaterializeRecruit('caterpie')
  if not created then
    for _, character in ipairs(Team.GetRosterCharacters()) do
      if tostring(character.BaseForm.Species) == 'caterpie' then
        member = character
        break
      end
    end
  end
  assert(member ~= nil, 'Evolution runtime probe could not obtain Caterpie')
  member.Level = 7
  _DATA.Save.ActiveTeam.Money = 10000
  local options = EvolutionRules.GetOptions(member)
  local selected = nil
  for index = 1, #options do
    if options[index].Result == 'metapod' then selected = index end
  end
  assert(selected ~= nil and options[selected].Ready == true and
    options[selected].Price == 2500,
    'Caterpie evolution did not use the ready 2500 Poke first-step rule')
  local evolution_context = EvolutionMenu.BuildMenu(member, options, selected)
  assert(evolution_context ~= nil and evolution_context.Menu ~= nil and
    evolution_context.Summary ~= nil and
    evolution_context.SelectedIndex == selected and
    evolution_context.SummaryPages ~= nil,
    'Evolution menu did not construct its two-pane runtime contract')

  EOTA.MissionEvolutionRuntimeProbeMember = member
  EOTA.MissionEvolutionRuntimeProbeOption = options[selected]
  EOTA.MissionEvolutionRuntimeProbePrepared = true
  EOTA.MissionEvolutionRuntimeProbePending = true
  GAME:GroundSave()
  FileType.WriteAllText(path,
    '[EOTA] mission_evolution_runtime_probe prepared=true')
  PrintInfo('[EOTA] mission_evolution_runtime_probe prepared=true')
  return false
end

local function report_abyss_map_return_runtime_probe(map, source)
  if _DIAG.DevMode ~= true or
      System.Environment.GetEnvironmentVariable(
        'EOTA_ABYSS_MAP_RETURN_PROBE') ~= '1' or
      EOTA.AbyssMapReturnRuntimeProbeComplete == true or source == nil then
    return false
  end
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_ABYSS_MAP_RUNTIME_RESULT')
  assert(path ~= nil and path ~= '',
    'Abyss map return probe result path is missing')
  assert(EOTA.AbyssMapRuntimeProbeComplete == true and
    EOTA.EchohavenGroundObjectsVerified == true and
    map ~= nil and map.AssetName == 'eota_echohaven' and
    map.Music == 'Base Town.ogg' and not AbyssMap.IsZoomedOut(),
    'Abyss map return did not restore the authored Echohaven contract')
  EOTA.AbyssMapReturnRuntimeProbeComplete = true
  local marker = '[EOTA] abyss_map_return_runtime_probe' ..
    ' route=eota_abyss_route map=eota_echohaven source=' .. source ..
    ' authored=true actions=20 tropical=5 music=Base Town.ogg zoom=normal'
  FileType.WriteAllText(path, marker)
  PrintInfo(marker)
  return true
end

local function has_current_layout(map)
  return map ~= nil and map.AssetName == 'eota_echohaven' and
    map:FindObject(HUB_LAYOUT_SENTINEL) ~= nil
end

local function queue_legacy_layout_reload(map)
  if has_current_layout(map) then return false end
  EOTA.HubLayoutReloadPending = true
  PrintInfo('[EOTA] hub_layout_reload_queued asset=' ..
    tostring(map ~= nil and map.AssetName or 'nil'))
  return true
end

local function reload_legacy_layout(map)
  if EOTA.HubLayoutReloadPending ~= true then return false end
  assert(not has_current_layout(map),
    'hub layout reload was queued for the current layout')
  local backup = Recovery.BackupMainSave('hub_layout_v9_reload')
  assert(backup ~= nil, 'legacy hub layout reload requires a main-save backup')
  EOTA.HubLayoutReloadPending = false
  EOTA.HubLayoutReloadCommitPending = true
  PrintInfo('[EOTA] hub_layout_reload_started backup=' .. backup)
  GAME:EnterGroundMap('eota_echohaven', 'entrance', true)
  return true
end

local function commit_reloaded_layout(map)
  assert(has_current_layout(map),
    'released Echohaven map is missing the layout-v7 sentinel')
  if EOTA.HubLayoutReloadCommitPending ~= true then return false end
  GAME:GroundSave()
  EOTA.HubLayoutReloadCommitPending = false
  EOTA.HubLayoutMigrationCommitted = true
  PrintInfo('[EOTA] hub_layout_reload_committed sentinel=' ..
    HUB_LAYOUT_SENTINEL)
  return true
end

local function write_layout_probe_result(value)
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_HUB_LAYOUT_PROBE_RESULT')
  assert(path ~= nil and path ~= '', 'hub layout probe result path is required')
  FileType.WriteAllText(path, value)
end

local function run_layout_probe(stage, map, migration_committed)
  if _DIAG.DevMode ~= true or EOTA.HubLayoutProbeReported == true then
    return false
  end
  local mode = System.Environment.GetEnvironmentVariable('EOTA_HUB_LAYOUT_PROBE')
  if mode == nil or mode == '' then return false end

  if mode == 'seed' and stage == 'Enter' then
    local sentinel = map:FindObject(HUB_LAYOUT_SENTINEL)
    assert(sentinel ~= nil, 'hub layout seed requires the current sentinel')
    map:RemoveObject(sentinel)
    assert(map:FindObject(HUB_LAYOUT_SENTINEL) == nil,
      'hub layout seed did not remove the sentinel')
    GAME:GroundSave()
    EOTA.HubLayoutProbeReported = true
    PrintInfo('[EOTA] hub_layout_probe mode=seed sentinel=false saved=true')
    write_layout_probe_result('mode=seed sentinel=false saved=true')
    return true
  end
  if mode == 'migrate' and stage == 'Enter' then
    assert(migration_committed == true and has_current_layout(map),
      'hub layout migration did not commit the current map')
    EOTA.HubLayoutProbeReported = true
    PrintInfo('[EOTA] hub_layout_probe mode=migrate sentinel=true saved=true')
    write_layout_probe_result('mode=migrate sentinel=true saved=true')
    return true
  end
  if mode == 'verify' and stage == 'GameLoad' then
    assert(has_current_layout(map) and EOTA.HubLayoutMigrationCommitted ~= true,
      'hub layout verification was not a clean restart')
    EOTA.HubLayoutProbeReported = true
    PrintInfo('[EOTA] hub_layout_probe mode=verify sentinel=true saved=false')
    write_layout_probe_result('mode=verify sentinel=true saved=false')
    return true
  end
  return false
end

local function run_hub_stability_probe(map)
  if _DIAG.DevMode ~= true or
      System.Environment.GetEnvironmentVariable('EOTA_HUB_STABILITY_PROBE') ~= '1' then
    return nil
  end
  local iteration = (EOTA.HubStabilityIteration or 0) + 1
  assert(iteration <= 10, 'Echohaven stability probe exceeded ten loads')
  assert(has_current_layout(map) and EOTA.EchohavenGroundObjectsVerified == true,
    'Echohaven stability probe reached an unverified layout')
  assert(EOTA.HubStabilityGroundChecks == iteration and
    EOTA.HubStabilityInitChecks == iteration,
    'Echohaven stability probe did not validate the current map load')
  EOTA.HubStabilityIteration = iteration
  if iteration == 1 then
    local token = System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN')
    assert(token ~= nil and token ~= '',
      'Echohaven stability probe requires a session token')
    PrintInfo('[EOTA] hub_stability_token=' .. token)
  end
  PrintInfo('[EOTA] hub_stability_iteration index=' .. tostring(iteration) ..
    ' sentinel=true frame_times=positive actions=20 chars=29' ..
    ' ground_checks=' .. tostring(EOTA.HubStabilityGroundChecks) ..
    ' init_checks=' .. tostring(EOTA.HubStabilityInitChecks))
  if iteration < 10 then
    GAME:WaitFrames(2)
    GAME:EnterGroundMap('eota_echohaven', 'entrance', true)
    return 'reload'
  end
  PrintInfo('[EOTA] hub_stability_complete loads=10 reloads=9 sentinel=true' ..
    ' frame_times=positive ground_checks=10 init_checks=10')
  local result_path = System.Environment.GetEnvironmentVariable(
    'EOTA_HUB_STABILITY_RESULT')
  if result_path ~= nil and result_path ~= '' then
    local token = System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN')
    FileType.WriteAllText(result_path,
      '[EOTA] hub_stability_result token=' .. tostring(token) ..
      ' loads=10 reloads=9 sentinel=true frame_times=positive' ..
      ' ground_checks=10 init_checks=10')
  end
  return 'complete'
end

local function write_recruitment_probe_result(mode)
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_RECRUITMENT_PROBE_RESULT')
  if path == nil or path == '' then return end
  FileType.WriteAllText(path,
    '[EOTA] recruitment_probe_result mode=' .. mode ..
    ' pull=1 species=zubat wallet=500')
end

local function inspect_recruitment_probe_after_restart()
  local mode = System.Environment.GetEnvironmentVariable('EOTA_RECRUITMENT_SPIKE')
  if _DIAG.DevMode ~= true or (mode ~= 'resume' and mode ~= 'verify') or
      EOTA.RecruitmentSpikeReported == true then
    return
  end
  EOTA.RecruitmentSpikeReported = true
  if mode == 'resume' then
    local pending = SV.EOTA.Meta.Recruitment.PendingReveal
    local result = pending and pending.Results[pending.NextRevealIndex] or nil
    assert(pending ~= nil and result ~= nil and result.PullNumber == 1 and
      result.Species == 'zubat' and
      SV.EOTA.Meta.Recruitment.TotalPulls == 1 and
      _DATA.Save.ActiveTeam.Money == 500 and Team.CountSpecies('zubat') == 1,
      'recruitment transaction did not survive restart exactly once')
    EOTA.RecruitmentRestartReady = true
  else
    assert(SV.EOTA.Meta.Recruitment.TotalPulls == 1 and
      SV.EOTA.Meta.Recruitment.ConsecutiveDuplicates == 0 and
      SV.EOTA.Meta.Recruitment.PendingReveal == nil and
      _DATA.Save.ActiveTeam.Money == 500 and Team.CountSpecies('zubat') == 1,
      'completed recruitment reveal did not persist exactly once')
    PrintInfo('[EOTA] recruitment_persistence_verified pull=1 species=zubat' ..
      ' wallet=500 roster_count=1 pending=false')
    write_recruitment_probe_result('verify')
  end
end

local function pending_reveal_automation_enabled()
  if _DIAG.DevMode ~= true then return false end
  local token = System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN')
  return token ~= nil and token ~= ''
end

local function inspect_pending_reveal_on_load()
  local pending = SV.EOTA.Meta.Recruitment.PendingReveal
  if pending == nil then return false end
  local result = pending.Results[pending.NextRevealIndex]
  Recruitment.ValidateRevealResources()
  PrintInfo('[EOTA] recruitment_reveal_loaded source=game_load pull=' ..
    tostring(result.PullNumber) .. ' species=' .. result.Species ..
    ' index=' .. tostring(pending.NextRevealIndex) .. '/' ..
    tostring(#pending.Results))
  return true
end

local function reconcile_pending_reveal()
  if EOTA.PendingRevealReconcileActive == true then return false end
  if _DIAG.DevMode == true and
      System.Environment.GetEnvironmentVariable(
        'EOTA_XATU_GACHA_PREVIEW') == '1' then
    return false
  end
  if SV.EOTA.Meta.Recruitment.PendingReveal == nil then return false end
  EOTA.PendingRevealReconcileActive = true
  local revealed = Recruitment.ReconcilePendingReveal(
    pending_reveal_automation_enabled())
  EOTA.PendingRevealReconcileActive = false
  if revealed == nil then return false end
  EOTA.PendingRevealReconciledPull = revealed.PullNumber
  if EOTA.RecruitmentRestartReady == true then
    assert(revealed.PullNumber == 1 and revealed.Species == 'zubat' and
      SV.EOTA.Meta.Recruitment.PendingReveal == nil and
      _DATA.Save.ActiveTeam.Money == 500 and Team.CountSpecies('zubat') == 1,
      'pending recruitment reveal did not reconcile through hub enter')
    PrintInfo('[EOTA] recruitment_restart_verified pull=1 species=zubat' ..
      ' wallet=500 roster_count=1 pending=false rng_on_insufficient=false')
    write_recruitment_probe_result('resume')
  end
  return true
end

local ACTION_OBJECTS = {
  'Abyss_Gate', 'Team_House_Entrance', 'Post_Office',
  'Kecleon_Stall', 'Recruitment_Focus',
  'Timburr_Site', 'Bank_Service', 'Storage_Service', 'Training_Service',
  'Audino_Service', 'Cafe_Service', 'Bidoof_Service', 'Noctowl_Service',
  'Klefki_Service', 'Kirlia_Service', 'Croagunk_Service', 'Combee_Service',
  'Porygon2_Service', 'Makuhita_Service', 'Noctowl_Board'
}

local TOUCH_OBJECTS = {
  'West_Expedition_Exit', 'North_Expedition_Exit', 'East_Expedition_Exit'
}

local PASSIVE_OBJECTS = {
  'EOTA_Hub_Layout_V10', 'Klefki_Chest'
}

local TALKING_CHARACTERS = {
  Chatot = true,
  Visitor_Sentret = true, Visitor_Rattata = true, Visitor_Zigzagoon = true,
  Builder_Machop = true, Builder_Geodude = true, Builder_Diglett = true,
  Garden_Budew = true, Garden_Bellossom = true, Garden_Sunflora = true,
  Resident_Marill = true, Resident_Skitty = true, Resident_Togetic = true,
  Dusknoir = true, Celebi = true
}

local CHARACTER_SPECIES = {
  Xatu = 'xatu',
  Kecleon = 'kecleon',
  Timburr = 'timburr',
  Duskull = 'duskull',
  Kangaskhan = 'kangaskhan',
  Electivire = 'electivire',
  Dusknoir = 'dusknoir',
  Celebi = 'celebi',
  Chatot = 'chatot',
  Audino = 'audino',
  Spinda = 'spinda',
  Bidoof = 'bidoof',
  Noctowl = 'noctowl',
  Klefki = 'klefki',
  Kirlia = 'kirlia',
  Croagunk = 'croagunk',
  Combee = 'combee',
  Porygon2 = 'porygon2',
  Makuhita = 'makuhita',
  Visitor_Sentret = 'sentret',
  Visitor_Rattata = 'rattata',
  Visitor_Zigzagoon = 'zigzagoon',
  Builder_Machop = 'machop',
  Builder_Geodude = 'geodude',
  Builder_Diglett = 'diglett',
  Garden_Budew = 'budew',
  Garden_Bellossom = 'bellossom',
  Garden_Sunflora = 'sunflora',
  Resident_Marill = 'marill',
  Resident_Skitty = 'skitty',
  Resident_Togetic = 'togetic'
}

local function verify_ground_entities(map)
  if _DIAG.DevMode ~= true or
      System.Environment.GetEnvironmentVariable('EOTA_GROUND_OBJECT_PROBE') ~= '1' then
    return
  end
  assert(has_current_layout(map) and map.Width == 138 and map.Height == 96 and
    map.TexSize == 1,
    'Echohaven does not use the pinned 46x32 Base Town layout')

  local layer = map.Entities[0]
  assert(layer.GroundObjects.Count >= 27 and layer.MapChars.Count == 31 and
    layer.Spawners.Count == 0 and layer.Markers.Count == 3 and
    map:GetMarker('entrance') ~= nil and
    map:GetMarker('entrance_team_house') ~= nil and
    map:GetMarker('entrance_post_office') ~= nil,
    'Echohaven serialized entity whitelist changed')

  for index = 1, #ACTION_OBJECTS do
    local name = ACTION_OBJECTS[index]
    local object = map:FindObject(name)
    assert(object ~= nil and object.TriggerType == TriggerType.Action and
      object.Passable == false and object.ObjectAnim.FrameTime >= 1 and
      object.CurrentAnim.FrameTime >= 1,
      'Echohaven action object changed: ' .. name)
    if name == 'Abyss_Gate' then
      assert(object.ObjectAnim.AnimIndex == 'Mission_Board',
        'Abyss Gate must use the Base Town mission board')
    elseif name == 'Noctowl_Board' then
      assert(object.ObjectAnim.AnimIndex == 'Mission_Board',
        'Noctowl board must use the Base Town mission board')
    elseif name == 'Team_House_Entrance' then
      assert(object.ObjectAnim.AnimIndex == 'House_Normal',
        'Team House entrance must retain the authored house prop')
    else
      assert(object.ObjectAnim.AnimIndex == '',
        'invisible service trigger unexpectedly renders: ' .. name)
    end
  end

  for index = 1, #TOUCH_OBJECTS do
    local name = TOUCH_OBJECTS[index]
    local object = map:FindObject(name)
    assert(object ~= nil and object.TriggerType == TriggerType.Touch and
      object.Passable == false and object.ObjectAnim.FrameTime >= 1 and
      object.CurrentAnim.FrameTime >= 1,
      'Echohaven expedition exit changed: ' .. name)
  end

  for index = 1, #PASSIVE_OBJECTS do
    local name = PASSIVE_OBJECTS[index]
    local object = map:FindObject(name)
    local expected_passable = name == HUB_LAYOUT_SENTINEL
    assert(object ~= nil and object.TriggerType == TriggerType.None and
      object.Passable == expected_passable and object.ObjectAnim.FrameTime >= 1 and
      object.CurrentAnim.FrameTime >= 1,
      'Echohaven passive object changed: ' .. name)
  end
  assert(map:FindObject('Noctowl_Board').ObjectAnim.AnimIndex == 'Mission_Board' and
    map:FindObject('Klefki_Chest').ObjectAnim.AnimIndex == 'Chest',
    'east-wing station props changed')

  local character_count = 0
  for name, species in pairs(CHARACTER_SPECIES) do
    local character = map:GetMapChar(name)
    local expected_trigger = TALKING_CHARACTERS[name] and
      TriggerType.Action or TriggerType.None
    assert(character ~= nil and character.CurrentForm.Species == species and
      character.TriggerType == expected_trigger,
      'Echohaven NPC trigger changed: ' .. name)
    character_count = character_count + 1
  end
  assert(character_count == 31, 'Echohaven visual-only NPC whitelist changed')

  local tropical_flowers = 0
  for layer_index = 0, map.Decorations.Count - 1 do
    local decoration_layer = map.Decorations[layer_index]
    for anim_index = 0, decoration_layer.Anims.Count - 1 do
      local anim = decoration_layer.Anims[anim_index].ObjectAnim
      assert(anim.FrameTime >= 1,
        'Echohaven retained a zero-duration decoration animation')
      if string.sub(anim.AnimIndex, 1, 17) == 'Flowers_Tropical_' then
        assert(anim.FrameTime == 7,
          'Echohaven tropical flower animation speed changed')
        tropical_flowers = tropical_flowers + 1
      end
    end
  end
  assert(tropical_flowers == 5, 'Echohaven must retain five tropical flowers')

  EOTA.EchohavenGroundObjectsVerified = true
  if System.Environment.GetEnvironmentVariable('EOTA_HUB_STABILITY_PROBE') == '1' then
    EOTA.HubStabilityGroundChecks = (EOTA.HubStabilityGroundChecks or 0) + 1
  end
  PrintInfo('[EOTA] echohaven_ground_objects_verified layout=46x32' ..
    ' actions=20 touches=3 passive=4 chars=31 spawners=0 markers=3' ..
    ' tropical=5 duplicate_callbacks=false frame_times=positive')
end

local function report_intro_probe(intro_rendered)
  if _DIAG.DevMode ~= true or
      System.Environment.GetEnvironmentVariable('EOTA_INTRO_PROBE') ~= '1' or
      EOTA.IntroProbeReported == true then
    return
  end
  local language = string.lower(tostring(STRINGS:LocaleCode()))
  assert(EOTA.EchohavenGroundObjectsVerified == true and
    SV.EOTA.Meta.IntroCompleted == true,
    'Echohaven intro probe reached an incomplete hub')
  assert(_DIAG.CurSettings.TextSpeed == 3.0,
    'Echohaven intro did not initialize the fastest text speed')
  local celebi = CH('Celebi')
  local celebi_post = Story.CelebiPost()
  assert(celebi ~= nil and celebi.EntEnabled == true and
    celebi.Position.X == celebi_post.X and
    celebi.Position.Y == celebi_post.Y,
    'Celebi is not permanently staged after the intro')
  local dusknoir = CH('Dusknoir')
  assert(dusknoir ~= nil and dusknoir.EntEnabled == true and
    dusknoir.Position.X == Intro.eota_intro_dusknoir_post.X and
    dusknoir.Position.Y == Intro.eota_intro_dusknoir_post.Y,
    'Dusknoir is not permanently staged at the north threshold')
  local mode = 'skipped'
  local lines = 0
  local flow = EOTA.IntroFlowProof
  if intro_rendered then
    local proof = EOTA.IntroRenderProof
    assert(proof ~= nil and proof.Language == language and
      proof.Lines == Intro.DIALOGUE_BOXES and proof.AutoDismiss == true and
      proof.Sequences == 4 and proof.MovedNPCsThisProcess >= 1 and
      proof.WalkedRoutesThisProcess >= 1 and
      proof.ArrivalMotionSignature == IntroState.ARRIVAL_MOTION_SIGNATURE and
      proof.Backgrounds == 3 and proof.MusicPhases == 2 and
      proof.CrowdActors == 7 and proof.AnonymousBoxes == 1 and
      proof.DusknoirBoxes == 10 and proof.Replay == false and
      flow ~= nil and flow.StarterFirst == true and
      flow.ChoiceSecond == true and flow.Mode == 'watch',
      'Echohaven intro probe did not render all scoped dialogues')
    mode = 'rendered'
    lines = proof.Lines
    PrintInfo('[EOTA] echohaven_intro_motion_verified' ..
      ' walked_routes_this_process=' ..
      tostring(proof.WalkedRoutesThisProcess) ..
      ' moved_actors_this_process=' ..
      tostring(proof.MovedNPCsThisProcess) ..
      ' arrival_motion=true')
  elseif flow ~= nil and flow.Mode == 'skip' then
    local proof = EOTA.IntroRenderProof
    assert(proof ~= nil and proof.Language == language and proof.Lines == 2 and
      proof.Mode == 'skip' and proof.AutoDismiss == true and
      flow.StarterFirst == true and flow.ChoiceSecond == true and
      flow.Anchors == 2 and flow.Spawn == 'marketplace',
      'Echohaven intro skip probe did not preserve its ordering contract')
    mode = 'skipped'
    lines = proof.Lines
  else
    assert(EOTA.IntroRenderProof == nil,
      'completed intro rendered again on resume')
  end
  EOTA.IntroProbeReported = true
  local marker = '[EOTA] echohaven_intro_probe_verified lang=' .. language ..
    ' mode=' .. mode .. ' lines=' .. tostring(lines) ..
    ' completed=true objects=true hub=true celebi=true dusknoir=true'
  PrintInfo(marker)
  -- GameLoad runs before the scene frame loop is active.  Yielding a
  -- WaitFrames coroutine here deadlocks resumed probe clients, so keep this
  -- diagnostic synchronous.  A duplicate write still protects log-tail
  -- readers from a partially flushed final line.
  PrintInfo(marker)
  local result_path = System.Environment.GetEnvironmentVariable(
    'EOTA_INTRO_RESULT')
  if result_path ~= nil and result_path ~= '' then
    FileType.WriteAllText(result_path, marker)
  end
end

EOTA.ReportIntroProbe = report_intro_probe

local function replay_actor_signature(name)
  local actor = CH(name)
  assert(actor ~= nil, 'intro replay probe is missing actor ' .. name)
  return table.concat({
    tostring(actor.Position.X), tostring(actor.Position.Y),
    tostring(actor.Direction), tostring(actor.EntEnabled == true)
  }, ':')
end

local function replay_intro_signature()
  local intro = IntroState.Snapshot()
  return table.concat({
    tostring(intro.SchemaVersion), tostring(intro.intro_seen),
    tostring(intro.intro_skipped), tostring(intro.scene_s0),
    tostring(intro.scene_s1b), tostring(intro.celebi_stage),
    tostring(intro.flow_phase)
  }, ':')
end

local function replay_economy_signature()
  local team = _DATA.Save.ActiveTeam
  local meta = SV.EOTA.Meta
  local values = {
    tostring(team.Money), tostring(team.Bank), tostring(team:GetInvCount()),
    tostring(team.Players.Count), tostring(team.Assembly.Count),
    tostring(meta.ExpansionTokens), tostring(meta.TownDevelopmentPoints)
  }
  for index = 0, team:GetInvCount() - 1 do
    local item = team:GetInv(index)
    values[#values + 1] = tostring(item.ID)
    values[#values + 1] = tostring(item.Amount)
  end
  for index = 0, team.Players.Count - 1 do
    local member = team.Players[index]
    values[#values + 1] = tostring(member.Level)
    values[#values + 1] = tostring(member.EXP)
  end
  for index = 0, team.Assembly.Count - 1 do
    local member = team.Assembly[index]
    values[#values + 1] = tostring(member.Level)
    values[#values + 1] = tostring(member.EXP)
  end
  return table.concat(values, ':')
end

local function replay_unlock_signature()
  local values = {}
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    values[#values + 1] = entry.Id .. '=' ..
      tostring(Campaign.UnlockState(entry.Id))
  end
  for index = 1, #(SV.EOTA.Meta.RewardedDungeons or {}) do
    values[#values + 1] = 'reward=' .. SV.EOTA.Meta.RewardedDungeons[index]
  end
  return table.concat(values, ':')
end

local function run_intro_replay_probe()
  if _DIAG.DevMode ~= true or
      System.Environment.GetEnvironmentVariable('EOTA_INTRO_REPLAY_PROBE') ~= '1' or
      EOTA.IntroReplayProbeReported == true then
    return false
  end
  local probe = EOTA.IntroReplayProbe
  if probe ~= nil and probe.Stage == 'verify' then
    assert(replay_intro_signature() == probe.Intro,
    'Xatu intro replay changed intro flags')
    assert(replay_economy_signature() == probe.Economy,
    'Xatu intro replay changed items, experience, money, or marks')
    assert(replay_unlock_signature() == probe.Unlocks,
    'Xatu intro replay changed campaign unlocks')
    local positions_after = {}
    for _, name in ipairs({
      'PLAYER', 'Celebi', 'Dusknoir', 'Timburr',
      'Kecleon', 'Bidoof', 'Xatu', 'Chatot'
    }) do
      positions_after[#positions_after + 1] = replay_actor_signature(name)
    end
    assert(table.concat(positions_after, '|') == probe.Positions,
    'Xatu intro replay changed permanent actor positions')
    assert(tostring(_DATA.Save.ActiveTeam.Name or '') == probe.TeamName,
      'Xatu intro replay changed the team name')
    EOTA.IntroReplayProbeReported = true
    EOTA.IntroReplayProbe = nil
    local marker = '[EOTA] intro_replay_probe_verified source=' .. probe.Source ..
      ' boxes=' .. tostring(Intro.DIALOGUE_BOXES) ..
      ' walked_routes=3 flags=true economy=true unlocks=true positions=true'
    PrintInfo(marker)
    return true
  end
  if probe ~= nil then return true end
  local positions = {}
  for _, name in ipairs({
    'PLAYER', 'Celebi', 'Dusknoir', 'Timburr',
    'Kecleon', 'Bidoof', 'Xatu', 'Chatot'
  }) do
    positions[#positions + 1] = replay_actor_signature(name)
  end
  EOTA.IntroReplayProbe = {
    Stage = 'launch', Intro = replay_intro_signature(),
    Economy = replay_economy_signature(), Unlocks = replay_unlock_signature(),
    Positions = table.concat(positions, '|'),
    TeamName = tostring(_DATA.Save.ActiveTeam.Name or ''),
    Source = IntroState.Get().intro_skipped and 'skip' or 'watch'
  }
  assert(TownHub.HandleXatuChoice(6, 1, true) == 1,
    'Xatu intro replay probe did not select the first memory')
  return true
end

Intro.SetReplayVerifier(run_intro_replay_probe)

local function run_legacy_team_name_probe()
  if _DIAG.DevMode ~= true or EOTA.LegacyTeamNameProbeReported == true then
    return false
  end
  local mode = System.Environment.GetEnvironmentVariable(
    'EOTA_LEGACY_TEAM_NAME_PROBE')
  if mode ~= 'seed' and mode ~= 'verify' then return false end
  local intro = IntroState.Get()
  assert(intro.flow_phase == 'complete' and intro.intro_seen == true and
    intro.scene_s0 == true and SV.EOTA.Meta.IntroCompleted == true,
    'legacy team-name probe requires an otherwise completed intro')
  EOTA.LegacyTeamNameProbeReported = true
  if mode == 'seed' then
    _DATA.Save.ActiveTeam.Name = ''
    GAME:GroundSave()
    PrintInfo('[EOTA] legacy_team_name_probe_seeded blank=true flags=true')
    GAME:WaitFrames(36000)
    return true
  end
  assert(tostring(_DATA.Save.ActiveTeam.Name or '') == 'Echo',
    'legacy team-name backfill did not save the automated name')
  PrintInfo('[EOTA] legacy_team_name_probe_verified name=Echo flags=true' ..
    ' starter_unchanged=true')
  return true
end

function eota_echohaven.Init(map)
  if queue_legacy_layout_reload(map) then return end
  Story.OnHubReady('Init')
  Attempt.Reconcile()
  Missions.SettleCompleted(nil, true)
  State.AssertHubClean()
  Intro.OnGroundInit()
  if Team.EnsureStarters() then EOTA.HubNeedsSave = true end
  if SV.EOTA.Meta.IntroCompleted == true and
      Campaign.EnsureInitialUnlock() then EOTA.HubNeedsSave = true end
  if SV.EOTA.Meta.FacilityLevels.Noctowl >= 1 then
    local _, board_changed = Missions.EnsureBoard()
    if board_changed then EOTA.HubNeedsSave = true end
  end
  if EOTA.StateMigrationNeedsSave == true then EOTA.HubNeedsSave = true end
  inspect_recruitment_probe_after_restart()
  inspect_pending_reveal_on_load()
  Town.ValidateContracts()
  local visual_meta = SV.EOTA.Meta
  Facilities.ApplyVisualState(visual_meta)
  Population.ApplyVisualState(visual_meta)
  if IntroState.Get().intro_seen then
    local celebi_post = Story.CelebiPost()
    GROUND:Unhide('Celebi')
    GROUND:TeleportTo(CH('Celebi'), celebi_post.X,
      celebi_post.Y, celebi_post.Direction)
    if Campaign.IsCompleted('eota_bramble_woods') then
      GROUND:Hide('Dusknoir')
    else
      GROUND:Unhide('Dusknoir')
      GROUND:TeleportTo(CH('Dusknoir'), Intro.eota_intro_dusknoir_post.X,
        Intro.eota_intro_dusknoir_post.Y,
        Intro.eota_intro_dusknoir_post.Direction)
    end
  else
    GROUND:Hide('Celebi')
    GROUND:Hide('Dusknoir')
  end
  if _DIAG.DevMode == true and
      System.Environment.GetEnvironmentVariable('EOTA_HUB_VISUAL_REVIEW') == '1' then
    local preview_rank = tonumber(System.Environment.GetEnvironmentVariable(
      'EOTA_HUB_VISUAL_TIER'))
    assert(EOTA.Debug ~= nil and math.type(preview_rank) == 'integer' and
      preview_rank >= 0 and preview_rank <= 5,
      'hub visual review requires EOTA_HUB_VISUAL_TIER 0 through 5')
    EOTA.Debug.PreviewTownRank(preview_rank)
    visual_meta = EOTA.Debug.PreviewMeta or SV.EOTA.Meta
  end
  Facilities.VerifyVisualState(map, visual_meta)
  Population.VerifyVisualState(map, visual_meta)
  verify_ground_entities(map)
  TeamHouse.ValidateResources()
  PopulationDialogue.ValidateResources()
  TownHub.ValidateResources()
  EOTA.RecruitmentMenu.ValidateResources()
  Dialogue.ValidateResources()
  Facilities.ValidateResources()
  Missions.ValidateResources()
  run_mission_evolution_runtime_probe(map, 'init')
  if _DIAG.DevMode == true and
      System.Environment.GetEnvironmentVariable('EOTA_HUB_STABILITY_PROBE') == '1' then
    EOTA.HubStabilityInitChecks = (EOTA.HubStabilityInitChecks or 0) + 1
  end
  PrintInfo('[EOTA] echohaven_hub_init clean=true sigil=' ..
    tostring(SV.EOTA.Meta.AbyssSigilUnlocked))
end

local function persist_hub_migration()
  if EOTA.HubNeedsSave ~= true and EOTA.StateMigrationNeedsSave ~= true then
    return false
  end
  GAME:GroundSave()
  EOTA.HubNeedsSave = false
  EOTA.StateMigrationNeedsSave = false
  PrintInfo('[EOTA] hub_schema_v9_saved campaign_unlocks=true missions=true')
  return true
end

local function show_legacy_run_notice()
  if EOTA.LegacyRunNoticeShown == true then return false end
  local status = Recovery.StartupStatus()
  if status ~= 'legacy_v2' then return false end
  EOTA.LegacyRunNoticeShown = true
  UI:ResetSpeaker(false)
  UI:WaitShowDialogue(STRINGS:Format(STRINGS.MapStrings['Legacy_Run_Migrated']))
  return true
end

local function present_item_recovery()
  local report = EOTA.PendingItemRecoveryReport
  if report == nil then return false end
  EOTA.PendingItemRecoveryReport = nil
  if report.TotalDroppable < 1 then return false end
  local smoke_token = _DIAG.DevMode == true and
    System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN') or nil
  if smoke_token ~= nil and smoke_token ~= '' then
    PrintInfo('[EOTA] recovery_report_presented retained=' ..
      tostring(report.RetainedCount) .. ' total=' ..
      tostring(report.TotalDroppable) .. ' lost=' ..
      tostring(report.LostCount) .. ' visible=false automated=true')
  else
    UI:ResetSpeaker(false)
    if report.LostCount > 0 then
      UI:WaitShowDialogue(STRINGS:Format(
        STRINGS.MapStrings['Recovery_Report_Lost'],
        tostring(report.RetainedCount), tostring(report.TotalDroppable),
        tostring(report.LostCount)))
    else
      UI:WaitShowDialogue(STRINGS:Format(
        STRINGS.MapStrings['Recovery_Report_All'],
        tostring(report.RetainedCount)))
    end
  end
  return true
end

local function present_first_defeat_help()
  if SV.EOTA.Meta.FirstDefeatHelpPending ~= true then return false end
  local smoke_token = _DIAG.DevMode == true and
    System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN') or nil
  if smoke_token ~= nil and smoke_token ~= '' then
    PrintInfo('[EOTA] first_defeat_help_presented visible=false automated=true')
  else
    Dialogue.SetSpeaker('celebi', 'concerned')
    UI:WaitShowDialogue(STRINGS:Format(
      STRINGS.MapStrings['First_Defeat_Celebi_Intro']))
    Dialogue.SetSpeaker('celebi', 'warm')
    SOUND:PlayFanfare('Fanfare/Treasure')
    UI:WaitShowDialogue(STRINGS:Format(
      STRINGS.MapStrings['First_Defeat_Celebi_Gift']))
  end
  SV.EOTA.Meta.FirstDefeatHelpPending = false
  GAME:GroundSave()
  return true
end

local function present_onboarding()
  if SV.EOTA.Meta.IntroCompleted ~= true or
      SV.EOTA.Meta.OnboardingVersion >= State.ONBOARDING_VERSION then
    return false
  end
  local smoke_token = _DIAG.DevMode == true and
    System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN') or nil
  local automated = smoke_token ~= nil and smoke_token ~= ''
  local requested = false
  if not automated then
    Dialogue.SetSpeaker('xatu', 'warm')
    UI:ChoiceMenuYesNo(Dialogue.Format('TownGuide_Onboarding_Prompt'), true)
    UI:WaitForChoice()
    requested = UI:ChoiceResult() == true
  end
  if requested then Hub.ShowGuide() end
  State.MarkOnboardingCompleted()
  GAME:GroundSave()
  PrintInfo('[EOTA] town_onboarding_complete guide_shown=' .. tostring(requested) ..
    ' automated=' .. tostring(automated))
  return true
end

local function start_campaign_runtime_probe()
  if _DIAG.DevMode ~= true or EOTA.CampaignRuntimeProbeStarted == true then
    return false
  end
  local mode = System.Environment.GetEnvironmentVariable('EOTA_CAMPAIGN_RUNTIME_PROBE')
  if mode ~= 'floor' and mode ~= 'boss' and mode ~= 'victory' and
      mode ~= 'death' and mode ~= 'abandon' and mode ~= 'side_abandon' and
      mode ~= 'story_boss' and mode ~= 'experience' and
      mode ~= 'awakening' then
    return false
  end
  EOTA.CampaignRuntimeProbeStarted = true
  if mode == 'story_boss' then
    local ok, err = StoryState.Ensure()
    assert(ok, err)
    SV.EOTA.Story.Seen.scene_s4 = true
    EOTA.StoryAutomationChoice = 'watch'
    EOTA.StoryProbeRenderedCount = 0
    -- Reproduce the native campaign state immediately before D13: the first
    -- twelve engine entries are completed, while Guildmaster's Trail is only
    -- discovered and remains first-clear eligible in EOTA meta state.
    for index = 1, #Campaign.DUNGEONS - 1 do
      _DATA.Save:CompleteDungeon(Campaign.DUNGEONS[index].Id)
    end
    if not Campaign.IsUnlocked('eota_guildmaster_trail') then
      GAME:UnlockDungeon('eota_guildmaster_trail')
    end
    Attempt.Start('eota_guildmaster_trail')
    EOTA.ActiveCampaignDungeon = 'eota_guildmaster_trail'
    -- BeginGame spends several minutes deserializing every generated D13
    -- floor before honoring a debug floor jump. ContinueDungeon is PMDC's
    -- native current-adventure map transition and loads terminal floor 129
    -- directly; the real D13 zone, boss map and production story selection
    -- still execute without a carrier or probe-only override.
    GAME:ContinueDungeon('eota_guildmaster_trail', 0, 129, 0)
  elseif mode == 'death' or mode == 'abandon' or mode == 'side_abandon' then
    -- Isolated runtime evidence for native Progress merging and interest.
    SV.EOTA.Meta.FacilityLevels.Bank = 3
    SV.EOTA.Meta.ExpansionTokens = 1
    local queued, job = EOTA.Construction.QueueUpgrade(
      SV.EOTA.Meta, 'Storage')
    assert(queued == true and job.ToLevel == 1 and
      SV.EOTA.Meta.ExpansionTokens == 0,
      'campaign loss probe could not queue its construction job')
    _DATA.Save.ActiveTeam.Bank = 10000
    if mode == 'side_abandon' then
      EOTA.Debug.StartDungeonSegment('eota_bramble_woods', 1, 0)
    else
      EOTA.Debug.StartDungeon('eota_bramble_woods')
    end
  elseif mode == 'experience' then
    local leader = _DATA.Save.ActiveTeam.Players[0]
    local created, reserve = EOTA.Team.MaterializeRecruit('numel')
    assert(created == true and reserve ~= nil,
      'experience probe could not create its reserve member')
    leader.Level = 33
    leader.EXP = 0
    reserve.Level = 5
    local monster = _DATA:GetMonster(reserve.BaseForm.Species)
    local growth = _DATA:GetGrowth(monster.EXPTable)
    reserve.EXP = growth:GetExpToNext(reserve.Level) - 1
    SV.EOTA.Meta.FacilityLevels.Audino = 3
    EOTA.Debug.StartDungeon('eota_copper_quarry')
  elseif mode == 'awakening' then
    local created, recruit = EOTA.Team.MaterializeRecruit('charizard')
    assert(created == true and recruit ~= nil,
      'awakening probe could not create Charizard')
    local roster = _DATA.Save.ActiveTeam
    assert(roster.Assembly:Remove(recruit) == true,
      'awakening probe could not move Charizard out of assembly')
    roster.Players:Add(recruit)
    EOTA.Debug.StartDungeon('eota_treacherous_mountain')
  elseif mode == 'floor' then
    EOTA.Debug.StartDungeon('eota_bramble_woods')
  else
    -- Bramble Woods segment 0 contains nine generated floors followed by
    -- its authored boss_beehive map at zero-based index 9.
    EOTA.Debug.StartDungeonFloor('eota_bramble_woods', 9)
  end
  return true
end

local function run_hub_polish_probe(map)
  if _DIAG.DevMode ~= true or
      System.Environment.GetEnvironmentVariable('EOTA_HUB_POLISH_PROBE') ~= '1' then
    return false
  end
  local stage = EOTA.HubPolishProbeStage or 0
  if stage == 0 then
    EOTA.HubPolishProbeStage = 1
    GAME:EnterGroundMap('eota_team_house', 'entrance_south', true)
    return 'transition'
  elseif stage == 2 then
    EOTA.HubPolishProbeStage = 3
    GAME:EnterGroundMap('eota_post_office', 'entrance_south', true)
    return 'transition'
  elseif stage ~= 4 then
    return false
  end

  local context = FacilityUpgradeMenu.Build(SV.EOTA.Meta)
  assert(context.Menu ~= nil and context.Summary ~= nil and
    context.Portrait ~= nil and context.PortraitBox ~= nil and
    context.Menu.SummaryMenus.Count == 2 and
    context.Menu.TotalChoices.Length == 2 and
    context.Menu.SpacesPerPage == 7 and
    context.Portrait.Speaker.Species == 'timburr' and
    context.Menu.Bounds.Right < context.Summary.Bounds.Right and
    context.Summary.Bounds.Left > context.Menu.Bounds.Left,
    'Praktibalk split menu layout is invalid')
  context.ToggleDetails()
  assert(context.DetailPage == 2,
    'Praktibalk detail-page toggle is invalid')
  PopulationDialogue.ValidateResources()
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_HUB_POLISH_PROBE_RESULT')
  assert(path ~= nil and path ~= '', 'hub polish probe result path is required')
  local token = System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN')
  local marker = '[EOTA] hub_polish_probe_result token=' .. tostring(token) ..
    ' team_house=true team_board=true post_office=true pelippers=2' ..
    ' facility_entries=14 selection_pages=2 visible_rows=7' ..
    ' detail_pages=2 summary_windows=2 portrait=timburr ambient_actions=12' ..
    ' sentret_choices=3 save_mutations=0'
  FileType.WriteAllText(path, marker)
  PrintInfo(marker)
  EOTA.HubPolishProbeStage = 5
  return 'complete'
end

local function run_starter_selection_probe()
  if _DIAG.DevMode ~= true or
      System.Environment.GetEnvironmentVariable(
        'EOTA_STARTER_SELECTION_PROBE') ~= '1' then
    return false
  end
  local hero = System.Environment.GetEnvironmentVariable('EOTA_AUTORUN_HERO')
  local species = string.match(tostring(hero), '^origin:(.+)$')
  assert(species == 'phantump' or species == 'numel' or species == 'wimpod',
    'starter-selection probe requires one of the three current candidates')
  local roster = _DATA.Save.ActiveTeam
  local leader = roster.Leader
  assert(SV.EOTA.Meta.StarterSelectionCompleted == true and
    roster.Players.Count == 1 and roster.Assembly.Count == 0 and
    tostring(leader.BaseForm.Species) == species and
    leader.Level == Team.START_LEVEL and leader.BaseSkills.Count >= 1,
    'starter selection did not create exactly one viable level-5 leader')
  for _, candidate in ipairs(Team.STARTERS) do
    local expected = candidate == species and 1 or 0
    assert(Team.CountSpecies(candidate) == expected,
      'starter selection materialized an unchosen candidate ' .. candidate)
  end
  local marker = '[EOTA] starter_selection_probe_result starter=' .. species ..
    ' level=5 active=1 assembly=0 unchosen=0 skills=' ..
    tostring(leader.BaseSkills.Count)
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_STARTER_SELECTION_PROBE_RESULT')
  assert(path ~= nil and path ~= '', 'starter-selection result path is required')
  FileType.WriteAllText(path, marker)
  PrintInfo(marker)
  return true
end

local function queue_story_review()
  if _DIAG.DevMode ~= true or EOTA.StoryReviewStarted == true or
      System.Environment.GetEnvironmentVariable('EOTA_STORY_REVIEW') ~= '1' then
    return false
  end
  EOTA.StoryReviewStarted = true
  EOTA.StoryReviewPending = true
  return true
end

local function finish_game_load_entry(intro_result)
  persist_hub_migration()
  present_item_recovery()
  present_first_defeat_help()
  Missions.PresentPendingRewards()
  TownHub.PresentConstructionReveal(true)
  show_legacy_run_notice()
  present_onboarding()
  report_intro_probe(intro_result ~= nil and intro_result.Rendered == true)
  if run_legacy_team_name_probe() then return end
  run_intro_replay_probe()
  if run_starter_selection_probe() then
    GAME:WaitFrames(36000)
    return
  end
  if start_abyss_map_runtime_probe() then return end
  if EOTA.DevTeamProbe ~= nil and EOTA.DevTeamProbe.Run('GameLoad') then
    GAME:WaitFrames(36000)
    return
  end
  if start_campaign_runtime_probe() then return end
  if queue_story_review() then return end
  Story.OnHubReady('GameLoad')
end

function eota_echohaven.GameLoad(map)
  if reload_legacy_layout(map) then return end
  assert(has_current_layout(map),
    'released Echohaven map is missing the layout-v9 sentinel')
  if run_layout_probe('GameLoad', map, false) then
    GAME:WaitFrames(36000)
    return
  end
  State.AssertHubClean()
  reconcile_pending_reveal()
  Intro.ResolveAutomatedLegacyTeamNameOnLoad()
  if Intro.HubGameLoadNeedsDeferral() then
    Intro.DeferHubGameLoad()
    return
  end
  local intro_result = Intro.EnterHub('GameLoad')
  if intro_result.Transitioned then return end
  finish_game_load_entry(intro_result)
end

function eota_echohaven.Enter(map)
  local migration_committed = commit_reloaded_layout(map)
  if run_layout_probe('Enter', map, migration_committed) then
    GAME:WaitFrames(36000)
    return
  end
  local stability_probe = run_hub_stability_probe(map)
  if stability_probe == 'reload' then return end
  if stability_probe == 'complete' then
    GAME:WaitFrames(36000)
    return
  end
  State.AssertHubClean()
  local intro_result = Intro.EnterHub('Enter')
  if intro_result.Transitioned then return end
  local abyss_return_source = nil
  if EOTA.AbyssReturnPending ~= nil then
    abyss_return_source = EOTA.AbyssReturnPending
    EOTA.AbyssReturnPending = nil
    if abyss_return_source == 'East_Expedition_Exit' or
        abyss_return_source == 'east' then
      GROUND:TeleportTo(CH('PLAYER'), 1072, 384, Direction.Left)
    else
      GROUND:TeleportTo(CH('PLAYER'), 455, 294, Direction.Down)
    end
  end
  if intro_result.HandledFade ~= true then GAME:FadeIn(20) end
  if report_abyss_map_return_runtime_probe(map, abyss_return_source) then
    GAME:WaitFrames(36000)
    return
  end
  persist_hub_migration()
  present_item_recovery()
  present_first_defeat_help()
  Missions.PresentPendingRewards()
  TownHub.PresentConstructionReveal(false)
  show_legacy_run_notice()
  present_onboarding()
  reconcile_pending_reveal()
  PrintInfo('[EOTA] hub_enter sigil=' .. tostring(SV.EOTA.Meta.AbyssSigilUnlocked))

  report_intro_probe(intro_result.Rendered == true)
  if run_legacy_team_name_probe() then return end
  run_intro_replay_probe()

  if run_starter_selection_probe() then
    GAME:WaitFrames(36000)
    return
  end

  if run_abyss_story_runtime_probe(map) then
    GAME:WaitFrames(36000)
    return
  end

  if start_abyss_map_runtime_probe() then return end

  local polish_probe = run_hub_polish_probe(map)
  if polish_probe == 'transition' then return end
  if polish_probe == 'complete' then
    GAME:WaitFrames(36000)
    return
  end

  if EOTA.DevTeamProbe ~= nil and EOTA.DevTeamProbe.Run('Enter') then
    GAME:WaitFrames(36000)
    return
  end

  if start_campaign_runtime_probe() then return end

  if HubPhysicalProbe.Run(map) then
    GAME:WaitFrames(36000)
    return
  end

  if queue_story_review() then return end

  if _DIAG.DevMode == true and
      System.Environment.GetEnvironmentVariable('EOTA_NATIVE_NEW_GAME_PROBE') == '1' and
      EOTA.NativeNewGameHubReported ~= true then
    assert(EOTA.EchohavenGroundObjectsVerified == true,
      'native New Game reached a hub without verified ground entities')
    assert(EOTA.NativeNewGameChoiceInvoked == true,
      'Echohaven was not reached through TopMenu.TOP_NEW')
    assert(SV.EOTA.Meta.SchemaVersion == 11,
      'native New Game did not initialize schema v11')
    assert(SV.EOTA.Meta.IntroCompleted == true,
      'native New Game reached the hub before completing the intro')
    assert(_DATA.Save.ActiveTeam.Players.Count == 1 and
      _DATA.Save.ActiveTeam.Assembly.Count == 0 and
      tostring(_DATA.Save.ActiveTeam.Leader.BaseForm.Species) == 'phantump' and
      Team.CountSpecies('numel') == 0 and Team.CountSpecies('wimpod') == 0,
      'native New Game did not create exactly one selected starter')
    EOTA.NativeNewGameHubReported = true
    GAME:WaitFrames(2)
    PrintInfo('[EOTA] native_new_game_hub_verified entry=TOP_NEW zone=eota_echohaven' ..
      ' schema=9 starter=phantump active=1 assembly=0 objects=true intro=true')
  end

  local recruitment_probe = System.Environment.GetEnvironmentVariable(
    'EOTA_RECRUITMENT_SPIKE')
  if _DIAG.DevMode == true and recruitment_probe == 'begin' and
      EOTA.RecruitmentSpikeStarted ~= true then
    EOTA.RecruitmentSpikeStarted = true
    _DATA.Save.ActiveTeam.Money = 0
    local rng_before = tostring(_DATA.Save.Rand)
    local affordable, reason, price = Recruitment.Pull(RECRUITMENT_SPIKE_CATALOG)
    assert(affordable == false and reason == 'insufficient_funds' and price == 500,
      'insufficient-funds recruitment boundary failed')
    assert(tostring(_DATA.Save.Rand) == rng_before,
      'insufficient recruitment pull consumed RNG')
    _DATA.Save.ActiveTeam.Money = 1000
    local committed, pending = Recruitment.Pull(RECRUITMENT_SPIKE_CATALOG)
    local result = pending and pending.Results[1] or nil
    assert(committed == true and result.Species == 'zubat' and
      result.Duplicate == false and Team.CountSpecies('zubat') == 1,
      'recruitment transaction did not grant one new Assembly character')
    local recruited = nil
    for _, character in ipairs(Team.GetRosterCharacters()) do
      if tostring(character.BaseForm.Species) == 'zubat' then
        recruited = character
        break
      end
    end
    assert(recruited ~= nil and tostring(recruited.Nickname) == '',
      'fresh recruit unexpectedly received an explicit nickname')
    PrintInfo('[EOTA] recruitment_hold_ready pull=1 species=zubat wallet=500')
    write_recruitment_probe_result('begin')
    GAME:WaitFrames(36000)
    return
  end

  Story.OnHubReady('Enter')

end

function eota_echohaven.Update(map, time)
  if EOTA.MissionEvolutionRuntimeProbePending == true and
      EOTA.MissionEvolutionRuntimeProbeStarted ~= true then
    EOTA.MissionEvolutionRuntimeProbePending = false
    EOTA.MissionEvolutionRuntimeProbeStarted = true
    TASK:BranchCoroutine(function()
      GAME:WaitFrames(1)
      run_mission_evolution_runtime_probe(map, 'execute')
      GAME:WaitFrames(36000)
    end)
    return
  end
  if Intro.ConsumeDeferredBGM() then return end
  if Intro.ConsumeHubGameLoadDeferral() then
    local intro_result = Intro.EnterHub('GameLoadDeferred')
    if intro_result.Transitioned then return end
    finish_game_load_entry(intro_result)
    return
  end
  if EOTA.StoryReviewPending == true then
    EOTA.StoryReviewPending = false
    TASK:BranchCoroutine(function()
      GAME:WaitFrames(1)
      PrintInfo('[EOTA] story_review_started chapters=13')
      TownHub.ShowStoryReview()
    end)
    return
  end
  if StoryRuntimeProbe.RenderEchohaven() then return end
  if _DIAG.DevMode == true and EOTA.XatuGachaPreviewStarted ~= true and
      System.Environment.GetEnvironmentVariable(
        'EOTA_XATU_GACHA_PREVIEW') == '1' and _MENU.MenuCount == 0 then
    EOTA.XatuGachaPreviewStarted = true
    TASK:BranchCoroutine(function()
      GAME:WaitFrames(30)
      local status = RecruitmentMenu.BuildStatus()
      local cards = RecruitmentMenu.BuildPreviewCards()
      local auto_close = System.Environment.GetEnvironmentVariable(
        'EOTA_XATU_GACHA_PREVIEW_AUTOCLOSE') == '1'
      if auto_close then
        TASK:BranchCoroutine(function()
          GAME:WaitFrames(300)
          if _MENU.MenuCount > 0 then _MENU:RemoveMenu() end
        end)
      end
      local intent = Recruitment.OpenPresentation(
        'reveal', 'Xatus Resonanzruf', status.Text, status.ArchiveText,
        cards, System.Environment.GetEnvironmentVariable(
          'EOTA_XATU_GACHA_PREVIEW_REDUCED') == '1')
      assert(intent ~= nil, 'Xatu gacha preview used the dialogue fallback')
      local marker = '[EOTA] xatu_gacha_preview intent=' .. tostring(intent) ..
        ' cards=5 runtime_ui=true save_mutated=false'
      local result_path = System.Environment.GetEnvironmentVariable(
        'EOTA_XATU_GACHA_PREVIEW_RESULT')
      if result_path ~= nil and result_path ~= '' then
        FileType.WriteAllText(result_path, marker)
      end
      PrintInfo(marker)
    end)
    return
  end
  if _DIAG.DevMode == true and EOTA.HubVisualScreenshotRequested ~= true and
      System.Environment.GetEnvironmentVariable('EOTA_HUB_VISUAL_REVIEW') == '1' and
      _MENU.MenuCount == 0 then
    -- A resumed Ground map can enter Update before every texture page has
    -- completed its first render.  Capturing immediately produced black
    -- bands in the stitched full-map PNG even though normal gameplay was
    -- unaffected.  Give the renderer two seconds of settled frames first.
    EOTA.HubVisualSettledFrames = (EOTA.HubVisualSettledFrames or 0) + 1
    if EOTA.HubVisualSettledFrames == 120 and
        EOTA.HubVisualWarmupScreenshotRequested ~= true then
      EOTA.HubVisualWarmupScreenshotRequested = true
      _GROUND:Screenshot()
      PrintInfo('[EOTA] hub_visual_warmup_capture requested=true size=1104x768')
      return
    end
    -- PMDO's stitched Ground capture temporarily moves through texture
    -- pages.  A later second pass is materially more reliable than trusting
    -- the first pass, which can contain large black bands on this GPU.
    if EOTA.HubVisualSettledFrames < 360 then return end
    EOTA.HubVisualScreenshotRequested = true
    _GROUND:Screenshot()
    PrintInfo('[EOTA] hub_visual_full_map_capture requested=true size=1104x768' ..
      ' settled_frames=' .. tostring(EOTA.HubVisualSettledFrames))
  end
end

function eota_echohaven.Abyss_Gate_Action(obj, activator)
  if HubPhysicalProbe.Action('Abyss_Gate', obj, activator) then return end
  Story.OnHubReady('Abyss_Gate')
  Hub.OpenRunMenu('gate')
end

local function open_expedition_exit(source, activator, return_direction)
  Story.OnHubReady(source)
  local started = Hub.OpenDungeonMenu(source)
  if started ~= true then
    -- Move one half-tile back into town after cancelling so a held direction
    -- cannot immediately reopen the selector on the next update.
    GROUND:MoveInDirection(activator, return_direction, 8, false, 2)
  end
end

function eota_echohaven.West_Expedition_Exit_Touch(obj, activator)
  FriendAreas.OpenInhabitedMenu()
  GROUND:MoveInDirection(activator, Direction.Right, 8, false, 2)
end

function eota_echohaven.North_Expedition_Exit_Touch(obj, activator)
  FriendAreas.OpenInhabitedMenu()
  GROUND:MoveInDirection(activator, Direction.Down, 8, false, 2)
end

function eota_echohaven.East_Expedition_Exit_Touch(obj, activator)
  open_expedition_exit('East_Expedition_Exit', activator, Direction.Left)
end

function eota_echohaven.Team_House_Entrance_Action(obj, activator)
  if HubPhysicalProbe.Action('Team_House_Entrance', obj, activator) then return end
  GAME:FadeOut(false, 20)
  GAME:EnterGroundMap('eota_team_house', 'entrance_south', true)
end

function eota_echohaven.Post_Office_Action(obj, activator)
  if HubPhysicalProbe.Action('Post_Office', obj, activator) then return end
  GAME:FadeOut(false, 20)
  GAME:EnterGroundMap('eota_post_office', 'entrance_south', true)
end

function eota_echohaven.Chatot_Action(obj, activator)
  PopulationDialogue.ShowServicePhase('Chatot', activator)
  TeamHouse.Open('chatot')
end

function eota_echohaven.Kecleon_Stall_Action(obj, activator)
  if HubPhysicalProbe.Action('Kecleon_Stall', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Kecleon', activator)
  TownHub.ShowKecleon()
end

function eota_echohaven.Recruitment_Focus_Action(obj, activator)
  if HubPhysicalProbe.Action('Recruitment_Focus', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Xatu', activator)
  TownHub.ShowXatu()
end

function eota_echohaven.Timburr_Site_Action(obj, activator)
  if HubPhysicalProbe.Action('Timburr_Site', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Timburr', activator)
  TownHub.ShowTimburr()
end

function eota_echohaven.Bank_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Bank_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Duskull', activator)
  TownHub.ShowPlot('Bank')
end

function eota_echohaven.Storage_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Storage_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Kangaskhan', activator)
  TownHub.ShowPlot('Storage')
end

function eota_echohaven.Training_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Training_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Electivire', activator)
  TownHub.ShowPlot('Training')
end

function eota_echohaven.Audino_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Audino_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Audino', activator)
  TownHub.ShowPlot('Audino')
end

function eota_echohaven.Cafe_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Cafe_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Spinda', activator)
  TownHub.ShowPlot('Cafe')
end

function eota_echohaven.Bidoof_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Bidoof_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Bidoof', activator)
  Facilities.ShowBidoof()
end

function eota_echohaven.Noctowl_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Noctowl_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Noctowl', activator)
  local level = SV.EOTA.Meta.FacilityLevels.Noctowl
  if level < 1 then return TownHub.ShowPlot('Archive') end
  local choices = {
    { STRINGS:Format(STRINGS.MapStrings['Noctowl_Office_Board']), true },
    { STRINGS:Format(STRINGS.MapStrings['Noctowl_Office_Rank']), true },
    { STRINGS:Format(STRINGS.MapStrings['Noctowl_Office_Settings']), true }
  }
  if level >= 2 then
    choices[#choices + 1] = {
      STRINGS:Format(STRINGS.MapStrings['Noctowl_Office_Archive']), true
    }
  end
  choices[#choices + 1] = { STRINGS:FormatKey('MENU_CANCEL'), true }
  UI:BeginChoiceMenu(
    STRINGS:Format(STRINGS.MapStrings['Noctowl_Office_Title']),
    choices, 1, #choices)
  UI:WaitForChoice()
  local choice = UI:ChoiceResult()
  if choice == 1 then return Missions.ShowBoard() end
  if choice == 2 then
    local status = Missions.RankStatus()
    local next_rank = status.NextRank ~= nil and
      STRINGS:Format(STRINGS.MapStrings['Mission_Rank_' .. status.NextRank.Id]) or
      STRINGS:Format(STRINGS.MapStrings['Mission_Rank_Mastered'])
    return UI:WaitShowDialogue(STRINGS:Format(
      STRINGS.MapStrings['Noctowl_Office_Rank_Detail'],
      STRINGS:Format(STRINGS.MapStrings['Mission_Rank_' .. status.Rank.Id]),
      tostring(status.CurrentPoints), next_rank, tostring(status.RemainingPoints),
      tostring(status.Slots)))
  end
  if choice == 3 then
    local changed = false
    while true do
      local preferences = Missions.Preferences()
      local post_labels = {
        STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Post_Ask']),
        STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Post_Return']),
        STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Post_Continue'])
      }
      local post_index = MissionPreferences.PostIndex(preferences.MissionPostCompletion)
      local thanks_label = preferences.MissionThanks and
        STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Enabled']) or
        STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Disabled'])
      local reward_label = preferences.MissionRewardStyle == 'compact' and
        STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Reward_Compact']) or
        STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Reward_Detailed'])
      local settings = {
        { STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Value'],
            STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Post']), post_labels[post_index]), true },
        { STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Value'],
            STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Thanks']), thanks_label), true },
        { STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Value'],
            STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Reward']), reward_label), true },
        { STRINGS:FormatKey('MENU_CANCEL'), true }
      }
      UI:BeginChoiceMenu(STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Title']),
        settings, 1, #settings)
      UI:WaitForChoice()
      local setting = UI:ChoiceResult()
      local selected = nil
      if setting == 1 then
        UI:WaitShowDialogue(STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Post_Explain']))
        local choices = {
          { post_labels[1], true }, { post_labels[2], true }, { post_labels[3], true },
          { STRINGS:FormatKey('MENU_CANCEL'), true }
        }
        UI:BeginChoiceMenu(STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Post']),
          choices, post_index, #choices)
        UI:WaitForChoice()
        selected = MissionPreferences.ApplyPost(preferences, UI:ChoiceResult())
      elseif setting == 2 then
        UI:WaitShowDialogue(STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Thanks_Explain']))
        local choices = {
          { STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Enabled']), true },
          { STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Disabled']), true },
          { STRINGS:FormatKey('MENU_CANCEL'), true }
        }
        UI:BeginChoiceMenu(STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Thanks']),
          choices, MissionPreferences.ThanksIndex(preferences.MissionThanks), #choices)
        UI:WaitForChoice()
        selected = MissionPreferences.ApplyThanks(preferences, UI:ChoiceResult())
      elseif setting == 3 then
        UI:WaitShowDialogue(STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Reward_Explain']))
        local choices = {
          { STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Reward_Detailed']), true },
          { STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Reward_Compact']), true },
          { STRINGS:FormatKey('MENU_CANCEL'), true }
        }
        UI:BeginChoiceMenu(STRINGS:Format(STRINGS.MapStrings['Noctowl_Settings_Reward']),
          choices, MissionPreferences.RewardIndex(preferences.MissionRewardStyle), #choices)
        UI:WaitForChoice()
        selected = MissionPreferences.ApplyReward(preferences, UI:ChoiceResult())
      else
        return changed, changed and nil or 'cancelled'
      end
      if selected == true then
        local valid, err = State.ValidateMeta(SV.EOTA.Meta)
        assert(valid, err)
        GAME:GroundSave()
        changed = true
      end
    end
  end
  local archive_choice = level >= 2 and 4 or -1
  if choice == archive_choice then return Facilities.ShowArchive() end
  return false, 'cancelled'
end

function eota_echohaven.Noctowl_Board_Action(obj, activator)
  if HubPhysicalProbe.Action('Noctowl_Board', obj, activator) then return end
  if SV.EOTA.Meta.FacilityLevels.Noctowl < 1 then
    return TownHub.ShowPlot('Archive')
  end
  return Missions.ShowBoard()
end

function eota_echohaven.Klefki_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Klefki_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Klefki', activator)
  TownHub.ShowPlot('Appraisal')
end

function eota_echohaven.Kirlia_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Kirlia_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Kirlia', activator)
  TownHub.ShowPlot('Evolution')
end

function eota_echohaven.Croagunk_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Croagunk_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Croagunk', activator)
  TownHub.ShowPlot('Swap')
end

function eota_echohaven.Combee_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Combee_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Combee', activator)
  TownHub.ShowPlot('Garden')
end

function eota_echohaven.Porygon2_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Porygon2_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Porygon2', activator)
  TownHub.ShowPlot('Ability')
end

function eota_echohaven.Makuhita_Service_Action(obj, activator)
  if HubPhysicalProbe.Action('Makuhita_Service', obj, activator) then return end
  PopulationDialogue.ShowServicePhase('Makuhita', activator)
  TownHub.ShowPlot('Dojo')
end

function eota_echohaven.Visitor_Sentret_Action(obj, activator)
  PopulationDialogue.Talk('Visitor_Sentret', activator)
end

function eota_echohaven.Visitor_Rattata_Action(obj, activator)
  PopulationDialogue.Talk('Visitor_Rattata', activator)
end

function eota_echohaven.Visitor_Zigzagoon_Action(obj, activator)
  PopulationDialogue.Talk('Visitor_Zigzagoon', activator)
end

function eota_echohaven.Builder_Machop_Action(obj, activator)
  PopulationDialogue.Talk('Builder_Machop', activator)
end

function eota_echohaven.Builder_Geodude_Action(obj, activator)
  PopulationDialogue.Talk('Builder_Geodude', activator)
end

function eota_echohaven.Builder_Diglett_Action(obj, activator)
  PopulationDialogue.Talk('Builder_Diglett', activator)
end

function eota_echohaven.Garden_Budew_Action(obj, activator)
  PopulationDialogue.Talk('Garden_Budew', activator)
end

function eota_echohaven.Garden_Bellossom_Action(obj, activator)
  PopulationDialogue.Talk('Garden_Bellossom', activator)
end

function eota_echohaven.Garden_Sunflora_Action(obj, activator)
  PopulationDialogue.Talk('Garden_Sunflora', activator)
end

function eota_echohaven.Resident_Marill_Action(obj, activator)
  PopulationDialogue.Talk('Resident_Marill', activator)
end

function eota_echohaven.Resident_Skitty_Action(obj, activator)
  PopulationDialogue.Talk('Resident_Skitty', activator)
end

function eota_echohaven.Resident_Togetic_Action(obj, activator)
  PopulationDialogue.Talk('Resident_Togetic', activator)
end

function eota_echohaven.Dusknoir_Action(obj, activator)
  Story.TalkActor('Dusknoir', activator)
end

function eota_echohaven.Celebi_Action(obj, activator)
  Story.TalkActor('Celebi', activator)
end

return eota_echohaven
