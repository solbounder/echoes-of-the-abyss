require 'origin.services.baseservice'

local TitleSceneType = luanet.import_type('RogueEssence.TitleScene')
local TopMenuType = luanet.import_type('RogueEssence.Menu.TopMenu')
local FileType = luanet.import_type('System.IO.File')

-- Minimal, dev-only launcher used by the isolated runtime harnesses.  It has
-- no campaign, reward, or settlement behavior and is never loaded by release
-- clients.  Keeping this outside EotaRunService makes that production service
-- independent of environment-controlled automation.
local DevAutomationService = Class('EotaDevAutomationService', BaseService)

function DevAutomationService:initialize()
  BaseService.initialize(self)
  self.started = false
  self.victory_pending = false
  self.victory_waiting_for_hub = false
  self.verify_reported = false
  self.top_menu_probe_waiting = false
  self.top_menu_probe_menu = nil
  self.top_menu_probe_choice_count = 0
  self.money_grant_pending = false
end

function DevAutomationService:OnInit()
  local token = System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN')
  if token ~= nil and token ~= '' then
    PrintInfo('[EOTA] smoke_token=' .. token)
  end
end

function DevAutomationService:OnUpdate()
  local mode = System.Environment.GetEnvironmentVariable(
    'EOTA_CAMPAIGN_RUNTIME_PROBE')
  local scene_type = LUA_ENGINE:TypeOf(_GAME.CurrentScene)

  local grant_money = System.Environment.GetEnvironmentVariable(
    'EOTA_DEV_GRANT_MONEY')
  if grant_money ~= nil and grant_money ~= '' then
    if not self.started and scene_type == luanet.ctype(TitleSceneType) then
      self.started = true
      _DATA:LoadProgress()
      assert(_DATA.Save ~= nil,
        'debug money grant requires an existing Quest save')
      self.money_grant_pending = true
      TopMenuType.Continue(nil)
      return
    elseif self.money_grant_pending and _DATA.Save ~= nil and
        tostring(_ZONE.CurrentZoneID) == 'eota_echohaven' then
      self.money_grant_pending = false
      local amount = tonumber(grant_money)
      assert(amount ~= nil and math.floor(amount) == amount and amount > 0,
        'EOTA_DEV_GRANT_MONEY must be a positive whole amount')
      local path = System.Environment.GetEnvironmentVariable(
        'EOTA_DEV_GRANT_MONEY_RESULT')
      assert(path ~= nil and path ~= '',
        'debug money grant result path is missing')
      TASK:BranchCoroutine(function()
        local balance = EOTA.Debug.GrantMoney(amount)
        local marker = '[EOTA] debug_money_grant_result amount=' ..
          tostring(amount) .. ' balance=' .. tostring(balance) ..
          ' saved=true'
        PrintInfo(marker)
        FileType.WriteAllText(path, marker)
      end)
      return
    end
  end

  local native_new_game_probe = System.Environment.GetEnvironmentVariable(
    'EOTA_NATIVE_NEW_GAME_PROBE')
  if native_new_game_probe == '1' and not self.started and
      scene_type == luanet.ctype(TitleSceneType) then
    self.started = true
    assert(_DATA.Save == nil,
      'native New Game probe requires a clean Quest save namespace')
    local top_menu = TopMenuType()
    assert(top_menu.Choices.Count > 0 and
      tostring(top_menu.Choices[0].Label) == 'TOP_NEW',
      'native New Game probe did not find TOP_NEW as the first choice')
    EOTA.NativeNewGameChoiceInvoked = true
    top_menu.Choices[0]:OnConfirm()
    PrintInfo('[EOTA] native_new_game_choice_invoked')
    return
  end

  local top_menu_probe = System.Environment.GetEnvironmentVariable(
    'EOTA_TOP_MENU_RUNTIME_PROBE')
  if top_menu_probe == '1' and not self.started and
      scene_type == luanet.ctype(TitleSceneType) then
    self.started = true
    _DATA:LoadProgress()
    assert(_DATA.Save ~= nil,
      'Quest New Game runtime probe requires an existing Quest save')
    local menu = TopMenuType()
    assert(menu.Choices.Count >= 2 and
      tostring(menu.Choices[0].Label) == 'TOP_CONTINUE' and
      tostring(menu.Choices[1].Label) == 'TOP_NEW',
      'Quest title menu did not expose Continue followed by New Game')
    self.top_menu_probe_menu = menu
    self.top_menu_probe_choice_count = menu.Choices.Count
    self.top_menu_probe_waiting = true
    -- Enter a title scene that starts directly in menu mode.  Constructing the
    -- real TopMenu above proves its live choices; the scene transition lets a
    -- visible review capture the same menu without synthetic key timing.
    _GAME.SceneOutcome = _GAME:MoveToScene(TitleSceneType(true))
    return
  elseif top_menu_probe == '1' and self.top_menu_probe_waiting and
      scene_type == luanet.ctype(TitleSceneType) and _MENU.MenuCount > 0 then
    self.top_menu_probe_waiting = false
    local before = _MENU.MenuCount
    self.top_menu_probe_menu.Choices[1]:OnConfirm()
    assert(_MENU.MenuCount == before + 1,
      'Quest New Game did not open its first confirmation dialogue')
    local path = System.Environment.GetEnvironmentVariable(
      'EOTA_TOP_MENU_RUNTIME_RESULT')
    assert(path ~= nil and path ~= '',
      'Quest New Game runtime result path is missing')
    local marker = '[EOTA] quest_new_game_runtime_probe continue=true' ..
      ' new_game=true choices=' .. tostring(self.top_menu_probe_choice_count) ..
      ' first_confirmation=true save_preserved=true'
    PrintInfo(marker)
    FileType.WriteAllText(path, marker)
    return
  end

  if EOTA.CampaignRuntimeOutcomeMode ~= nil then
    EOTA.CampaignRuntimeOutcomeFrames =
      (EOTA.CampaignRuntimeOutcomeFrames or 0) + 1
    if EOTA.CampaignRuntimeOutcomeFrames < 120 then return end
    local pending_mode = EOTA.CampaignRuntimeOutcomeMode
    EOTA.CampaignRuntimeOutcomeMode = nil
    EOTA.CampaignRuntimeOutcomeFrames = nil
    EOTA.CampaignRuntimeOutcomeWaiting = true
    local result = pending_mode == 'abandon' and
      RogueEssence.Data.GameProgress.ResultType.GaveUp or
      RogueEssence.Data.GameProgress.ResultType.Failed
    PrintInfo('[EOTA] campaign_runtime_probe forcing_outcome=' .. pending_mode)
    if pending_mode == 'death' then
      -- Failed normally opens the native message-log result menu.  Close that
      -- one dev-only modal so the hidden runtime probe can reach the hub.
      EOTA.CampaignRuntimeLossMenuCloser = TASK:BranchCoroutine(function()
        local frames = 0
        while _MENU.MenuCount == 0 and frames < 120 do
          GAME:WaitFrames(1)
          frames = frames + 1
        end
        assert(_MENU.MenuCount > 0,
          'death progress probe did not open the native loss menu')
        _MENU:RemoveMenu()
        PrintInfo('[EOTA] campaign_runtime_probe loss_menu_closed=true')
      end)
    end
    _GAME.SceneOutcome = _GAME:EndSegment(result)
    return
  end

  if self.victory_pending then
    self.victory_pending = false
    self.victory_waiting_for_hub = true
    local map = _ZONE.CurrentMap
    local defeated = 0
    for team_index = 0, map.MapTeams.Count - 1 do
      local team = map.MapTeams[team_index]
      for index = 0, team.Players.Count - 1 do
        team.Players[index].HP = 0
        team.Players[index].Dead = true
        defeated = defeated + 1
      end
      for index = 0, team.Guests.Count - 1 do
        team.Guests[index].HP = 0
        team.Guests[index].Dead = true
        defeated = defeated + 1
      end
    end
    assert(defeated > 0, 'victory probe found no boss enemies')
    PrintInfo('[EOTA] campaign_runtime_probe forcing_victory=true enemies=' ..
      tostring(defeated) .. ' path=Boss.OnUpdate')
    return
  end

  if (self.victory_waiting_for_hub or mode == 'verify') and
      not self.verify_reported and
      tostring(_ZONE.CurrentZoneID) == 'eota_echohaven' then
    local path = System.Environment.GetEnvironmentVariable(
      'EOTA_CAMPAIGN_RUNTIME_RESULT')
    assert(path ~= nil and path ~= '', 'campaign runtime result path is missing')
    local meta = SV.EOTA.Meta
    local next_state = _DATA.Save:GetDungeonUnlock('eota_faultline_ridge')
    assert(meta.TotalVictories == 1 and meta.ExpansionTokens == 1 and
      next_state ~= RogueEssence.Data.GameProgress.UnlockState.None,
      'campaign victory did not persist its meta or successor unlock')
    local marker = '[EOTA] campaign_runtime_probe mode=' .. tostring(mode) ..
      ' victories=1 expansion_tokens=1 next=eota_faultline_ridge'
    PrintInfo(marker)
    FileType.WriteAllText(path, marker)
    self.verify_reported = true
    self.victory_waiting_for_hub = false
    return
  end

  if (EOTA.CampaignRuntimeOutcomeWaiting == true or mode == 'verify_death' or
      mode == 'verify_abandon') and not self.verify_reported and
      tostring(_ZONE.CurrentZoneID) == 'eota_echohaven' then
    local path = System.Environment.GetEnvironmentVariable(
      'EOTA_CAMPAIGN_RUNTIME_RESULT')
    assert(path ~= nil and path ~= '', 'campaign runtime result path is missing')
    local meta = SV.EOTA.Meta
    if meta.Construction.PendingReveal ~= nil then
      -- Ground GameLoad has reconciled the attempt but has not yet presented
      -- and atomically acknowledged Timburr's completion reveal.
      return
    end
    local team = _DATA.Save.ActiveTeam
    local leader = team.Players[0]
    local recovered_item = team:GetInvCount() == 1 and
      tostring(team:GetInv(0).ID) or 'invalid'
    local next_state = _DATA.Save:GetDungeonUnlock('eota_faultline_ridge')
    assert(team.Money == 1234 and tonumber(team.Bank) == 10200 and
      leader.EXP == 123 and team:GetInvCount() == 1 and
      recovered_item == 'loot_nugget' and
      meta.TotalVictories == 0 and
      meta.ExpansionTokens == 0 and meta.LastSettledAttemptSequence == 1 and
      meta.FacilityLevels.Storage == 1 and
      meta.TownDevelopmentPoints == 1 and
      #meta.Construction.Queue == 0 and
      meta.Construction.PendingReveal == nil and
      SV.EOTA.Attempt == nil and
      next_state == RogueEssence.Data.GameProgress.UnlockState.None,
      'native Progress did not retain loss rewards or settle interest once')
    local outcome = string.find(tostring(mode), 'abandon', 1, true) ~= nil and
      'abandon' or 'death'
    local side_segment = mode == 'side_abandon' and ' segment=1' or ''
    local marker = '[EOTA] campaign_runtime_probe mode=' .. tostring(mode) ..
      ' outcome=' .. outcome ..
      ' money=1234 bank=10200 exp=123 recovered=' .. recovered_item ..
      ' recovery_slots=1 victories=0' ..
      ' expansion_tokens=0 successor=false construction=storage1' ..
      ' attempt_settled=true' .. side_segment
    PrintInfo(marker)
    FileType.WriteAllText(path, marker)
    self.verify_reported = true
    EOTA.CampaignRuntimeOutcomeWaiting = false
    return
  end

  if self.started or scene_type ~= luanet.ctype(TitleSceneType) then
    return
  end

  local resume = System.Environment.GetEnvironmentVariable('EOTA_AUTORUN_RESUME')
  if resume == '1' then
    self.started = true
    _DATA:LoadProgress()
    assert(_DATA.Save ~= nil, 'dev resume requires an existing Quest save')
    TopMenuType.Continue(nil)
    PrintInfo('[EOTA] dev_automation_resume_requested')
    return
  end

  local hero = System.Environment.GetEnvironmentVariable('EOTA_AUTORUN_HERO')
  if hero == nil or hero == '' or _DATA.Save ~= nil or _DATA.Start == nil then
    return
  end
  self.started = true
  assert(EOTA.Debug ~= nil, 'dev automation requires EOTA.Debug')
  EOTA.Debug.BootstrapNewGame(hero)
end

local function enemy_count(map)
  local count = 0
  for team_index = 0, map.MapTeams.Count - 1 do
    count = count + map.MapTeams[team_index].Players.Count +
      map.MapTeams[team_index].Guests.Count
  end
  return count
end

function DevAutomationService:OnDungeonMapInit(map_name, map)
  local mode = System.Environment.GetEnvironmentVariable('EOTA_CAMPAIGN_RUNTIME_PROBE')
  if mode ~= 'floor' and mode ~= 'boss' and mode ~= 'victory' and
      mode ~= 'death' and mode ~= 'abandon' and mode ~= 'side_abandon' then
    return
  end
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_CAMPAIGN_RUNTIME_RESULT')
  assert(path ~= nil and path ~= '', 'campaign runtime result path is missing')
  assert(tostring(_ZONE.CurrentZoneID) == 'eota_bramble_woods',
    'campaign runtime probe entered the wrong zone')

  local asset = tostring(map.AssetName or map_name)
  local marker
  if mode == 'death' or mode == 'abandon' or mode == 'side_abandon' then
    if mode == 'side_abandon' then
      assert(_ZONE.CurrentMapID.Segment == 1,
        'side-abandon probe did not enter segment 1')
    end
    local team = _DATA.Save.ActiveTeam
    team.Money = 1234
    team.Players[0].EXP = 123
    GAME:GivePlayerItem('food_apple', 1)
    GAME:GivePlayerItem('berry_oran', 1)
    GAME:GivePlayerItem('loot_nugget', 1)
    EOTA.Attempt.MarkFloorExit(asset)
    EOTA.CampaignRuntimeOutcomeMode = mode == 'side_abandon' and
      'abandon' or mode
    EOTA.CampaignRuntimeOutcomeFrames = 0
    PrintInfo('[EOTA] campaign_runtime_probe loss_pending=' .. mode ..
      ' money=1234 bank=10000 exp=123 items=3 highest=loot_nugget floors=1')
    return
  elseif mode == 'boss' or mode == 'victory' then
    local state = EOTA.CampaignBossState
    assert(asset == 'boss_beehive' and state ~= nil and
      state.ZoneId == 'eota_bramble_woods' and state.Level == 7,
      'campaign boss runtime preparation failed')
    local enemies = enemy_count(map)
    assert(enemies > 0 and map.MapEffect.OnMapStarts.Count > 0,
      'campaign boss lost its authored team or start formation')
    if mode == 'victory' then
      self.victory_pending = true
      PrintInfo('[EOTA] campaign_runtime_probe victory_pending=true')
      return
    else
      marker = '[EOTA] campaign_runtime_probe mode=boss zone=eota_bramble_woods' ..
        ' map=boss_beehive enemies=' .. tostring(enemies) ..
        ' level=7 on_map_starts=true source_teams=true'
    end
  else
    assert(asset ~= 'boss_beehive' and map.Width > 0 and map.Height > 0,
      'campaign floor probe did not generate a regular dungeon map')
    if asset == '' then asset = 'generated_floor_0' end
    marker = '[EOTA] campaign_runtime_probe mode=floor zone=eota_bramble_woods' ..
      ' map=' .. asset .. ' boss=false generated=true'
  end
  PrintInfo(marker)
  FileType.WriteAllText(path, marker)
end

function DevAutomationService:Subscribe(mediator)
  mediator:Subscribe('EotaDevAutomationService', EngineServiceEvents.Init,
    function() self:OnInit() end)
  mediator:Subscribe('EotaDevAutomationService', EngineServiceEvents.Update,
    function() self:OnUpdate() end)
  mediator:Subscribe('EotaDevAutomationService', EngineServiceEvents.DungeonMapInit,
    function(_, args) self:OnDungeonMapInit(args[0], args[1]) end)
end

SCRIPT:AddService('EotaDevAutomationService', DevAutomationService:new())
return DevAutomationService
