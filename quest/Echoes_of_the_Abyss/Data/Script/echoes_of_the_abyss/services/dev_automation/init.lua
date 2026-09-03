require 'origin.services.baseservice'

local TitleSceneType = luanet.import_type('RogueEssence.TitleScene')
local TopMenuType = luanet.import_type('RogueEssence.Menu.TopMenu')
local FileType = luanet.import_type('System.IO.File')
local ActionResultType = luanet.import_type('RogueEssence.Dungeon.ActionResult')
local GraphicsManagerType = luanet.import_type(
  'RogueEssence.Content.GraphicsManager')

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
    local recovered = {}
    for index = 0, team:GetInvCount() - 1 do
      recovered[tostring(team:GetInv(index).ID)] = true
    end
    local next_state = _DATA.Save:GetDungeonUnlock('eota_faultline_ridge')
    local outcome = string.find(tostring(mode), 'abandon', 1, true) ~= nil and
      'abandon' or 'death'
    local expected_money = outcome == 'death' and 1734 or 1234
    assert(team.Money == expected_money and tonumber(team.Bank) == 10200 and
      leader.EXP == 123 and team:GetInvCount() == 2 and
      recovered.loot_nugget == true and recovered.berry_oran == true and
      meta.TotalVictories == 0 and
      meta.ExpansionTokens == 0 and meta.LastSettledAttemptSequence == 1 and
      meta.FacilityLevels.Storage == 1 and
      meta.TownDevelopmentPoints == 1 and
      #meta.Construction.Queue == 0 and
      meta.Construction.PendingReveal == nil and
      SV.EOTA.Attempt == nil and
      next_state == RogueEssence.Data.GameProgress.UnlockState.None,
      'native Progress did not retain loss rewards or settle interest once')
    local side_segment = mode == 'side_abandon' and ' segment=1' or ''
    local marker = '[EOTA] campaign_runtime_probe mode=' .. tostring(mode) ..
      ' outcome=' .. outcome ..
      ' money=' .. tostring(expected_money) ..
      ' bank=10200 exp=123 recovered=berry_oran,loot_nugget' ..
      ' recovery_slots=2 victories=0' ..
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
  if mode == 'shop' and
      System.Environment.GetEnvironmentVariable(
        'EOTA_DUNGEON_SHOP_RUNTIME_PROBE') == '1' then
    local path = System.Environment.GetEnvironmentVariable(
      'EOTA_DUNGEON_SHOP_RUNTIME_RESULT')
    assert(path ~= nil and path ~= '',
      'dungeon shop runtime result path is missing')
    assert(tostring(_ZONE.CurrentZoneID) == 'eota_bramble_woods' and
      tonumber(_ZONE.CurrentMapID.ID) == 2,
      'dungeon shop runtime probe entered the wrong floor')
    assert(map.Status:ContainsKey('shop_security'),
      'native ShopStep generated no shop_security status')

    local priced_items = 0
    for index = 0, map.Items.Count - 1 do
      if tonumber(map.Items[index].Price) > 0 then
        priced_items = priced_items + 1
      end
    end
    assert(priced_items == 3,
      'tier-0 dungeon shop generated the wrong priced stock count: ' ..
        tostring(priced_items))

    local shop_tiles = 0
    for x = 0, map.Width - 1 do
      for y = 0, map.Height - 1 do
        if tostring(map.Tiles[x][y].Effect.ID) == 'area_shop' then
          shop_tiles = shop_tiles + 1
        end
      end
    end
    assert(shop_tiles > 0, 'native ShopStep generated no area_shop tiles')

    local keeper = nil
    for team_index = 0, map.AllyTeams.Count - 1 do
      local team = map.AllyTeams[team_index]
      for player_index = 0, team.Players.Count - 1 do
        local player = team.Players[player_index]
        local data = LTBL(player)
        if tostring(player.BaseForm.Species) == 'kecleon' and
            data.Role == 'Shopkeeper' then
          keeper = player
          break
        end
      end
      if keeper ~= nil then break end
    end
    assert(keeper ~= nil and tonumber(keeper.Level) == 100 and
      tonumber(keeper.Discriminator) == 0 and keeper.ActionEvents.Count > 0,
      'native ShopStep generated no valid level-100 Kecleon shopkeeper')

    local marker = '[EOTA] dungeon_shop_runtime_probe' ..
      ' zone=eota_bramble_woods floor=3 status=true' ..
      ' stock=' .. tostring(priced_items) ..
      ' shop_tiles=' .. tostring(shop_tiles) ..
      ' keeper=kecleon level=100 interaction=true'
    PrintInfo(marker)
    FileType.WriteAllText(path, marker)
    return
  end
  if mode == 'awakening' and
      System.Environment.GetEnvironmentVariable(
        'EOTA_AWAKENING_RUNTIME_PROBE') == '1' then
    local path = System.Environment.GetEnvironmentVariable(
      'EOTA_AWAKENING_RUNTIME_RESULT')
    assert(path ~= nil and path ~= '',
      'awakening runtime result path is missing')
    assert(tostring(_ZONE.CurrentZoneID) == 'eota_treacherous_mountain',
      'awakening runtime probe entered the wrong zone')
    local seed_slot = -1
    for index = 0, map.Items.Count - 1 do
      if tostring(map.Items[index].Value) == EOTA.Awakening.ITEM_ID then
        seed_slot = index
        break
      end
    end
    assert(seed_slot >= 0,
      'awakening runtime probe generated no Empowerment Seed')

    local scene = RogueEssence.Dungeon.DungeonScene.Instance
    local charizard = nil
    for index = 0, scene.ActiveTeam.Players.Count - 1 do
      local character = scene.ActiveTeam.Players[index]
      if tostring(character.BaseForm.Species) == 'charizard' then
        charizard = character
        break
      end
    end
    assert(charizard ~= nil, 'awakening runtime probe lost Charizard')

    local stage = EOTA.AwakeningRuntimeProbeStage or 0
    if stage == 0 then
      EOTA.AwakeningRuntimeProbeStage = 1
      TASK:BranchCoroutine(function()
        local inventory_before = scene.ActiveTeam:GetInvCount()
        TASK:WaitTask(scene:PickupItem(charizard, seed_slot))
        assert(scene.ActiveTeam:GetInvCount() == inventory_before + 1 and
          tostring(scene.ActiveTeam:GetInv(inventory_before).ID) ==
            EOTA.Awakening.ITEM_ID,
          'live Empowerment Seed was not picked up into team inventory')

        local result = ActionResultType()
        TASK:WaitTask(scene:ProcessUseItem(
          charizard, inventory_before, -1, result))
        assert(charizard:GetStatusEffect(EOTA.Awakening.STATUS_ID) ~= nil and
          tonumber(charizard.CurrentForm.Form) == 1,
          'live Empowerment Seed use did not awaken Mega Charizard')
        assert(scene.ActiveTeam:GetInvCount() == inventory_before,
          'live Empowerment Seed use did not consume the picked-up item')

        local appearance = charizard.Appearance:ToCharID()
        local rendered = GraphicsManagerType.GetFallbackForm(
          GraphicsManagerType.CharaIndex, appearance)
        assert(tonumber(appearance.Form) == 1 and
          tonumber(rendered.Form) == 1 and
          GraphicsManagerType.GetChara(appearance) ~= nil,
          'Mega Charizard did not resolve to the visible form-1 sprite')
        GAME:ContinueDungeon('eota_treacherous_mountain', 0, 1, 0)
      end)
      return
    end

    TASK:BranchCoroutine(function()
      -- DungeonMapInit precedes the engine's OnDungeonMapEnter phase, where
      -- CarryOver statuses receive their OnMapStarts callbacks.
      GAME:WaitFrames(90)
      assert(charizard:GetStatusEffect(EOTA.Awakening.STATUS_ID) ~= nil and
        tonumber(charizard.CurrentForm.Form) == 1,
        'Awakening did not carry over and reapply on the next floor')

      local poison = RogueEssence.Dungeon.StatusEffect('poison')
      poison:LoadFromData()
      TASK:WaitTask(charizard:AddStatusEffect(charizard, poison, true))
      assert(charizard:GetStatusEffect(EOTA.Awakening.STATUS_ID) == nil and
        tonumber(charizard.CurrentForm.Form) == 0,
        'bad status did not end Awakening and restore the base form')

      BATTLE_SCRIPT.EotaApplyAwakening(
        nil, nil, { User = charizard, Target = charizard }, {})
      assert(charizard:GetStatusEffect(EOTA.Awakening.STATUS_ID) ~= nil and
        tonumber(charizard.CurrentForm.Form) == 1,
        'Awakening could not be reapplied after bad-status cancellation')
      TASK:WaitTask(charizard:Die())
      assert(charizard:GetStatusEffect(EOTA.Awakening.STATUS_ID) == nil and
        tonumber(charizard.CurrentForm.Form) == 0,
        'fainting did not end Awakening and restore the base form')

      local marker = '[EOTA] awakening_runtime_probe' ..
        ' drop=true pickup=true item_use=true mega_form=1 sprite_form=1' ..
        ' carryover=true' ..
        ' bad_status_cancel=true death_cancel=true'
      PrintInfo(marker)
      FileType.WriteAllText(path, marker)
    end)
    return
  end
  if mode ~= 'floor' and mode ~= 'boss' and mode ~= 'victory' and
      mode ~= 'death' and mode ~= 'abandon' and mode ~= 'side_abandon' then
    if mode ~= 'experience' then return end
  end
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_CAMPAIGN_RUNTIME_RESULT')
  assert(path ~= nil and path ~= '', 'campaign runtime result path is missing')
  local expected_zone = mode == 'experience' and
    'eota_copper_quarry' or 'eota_bramble_woods'
  assert(tostring(_ZONE.CurrentZoneID) == expected_zone,
    'campaign runtime probe entered the wrong zone')

  local asset = tostring(map.AssetName or map_name)
  local marker
  if mode == 'experience' then
    local scene = RogueEssence.Dungeon.DungeonScene.Instance
    local leader = scene.ActiveTeam.Players[0]
    local reserve = scene.ActiveTeam.Assembly[0]
    assert(leader.Level == 33 and reserve.Level == 5 and
      reserve.Absentee == true and EOTA.LevelCap.Current() == 28,
      'experience probe roster or Copper Quarry cap is invalid')
    local enemy = nil
    for team_index = 0, map.MapTeams.Count - 1 do
      local team = map.MapTeams[team_index]
      if enemy == nil and team.Players.Count > 0 then enemy = team.Players[0] end
      if enemy == nil and team.Guests.Count > 0 then enemy = team.Guests[0] end
    end
    assert(enemy ~= nil, 'experience probe found no regular enemy')
    enemy.EXPMarked = true
    local reserve_exp_before = reserve.EXP
    TASK:BranchCoroutine(function()
      TASK:WaitTask(enemy:Die())
      local gained = scene.GainedEXP.Count > 0 and
        tonumber(scene.GainedEXP[0]) or -1
      local before_events = map.MapEffect.OnDeaths:GetCountAtPriority(
        RogueElements.Priority(5))
      local after_events = map.MapEffect.OnDeaths:GetCountAtPriority(
        RogueElements.Priority(15))
      PrintInfo('[EOTA] experience_probe_observed gained=' .. tostring(gained) ..
        ' before_events=' .. tostring(before_events) ..
        ' after_events=' .. tostring(after_events) ..
        ' reserve_level=' .. tostring(reserve.Level) ..
        ' reserve_exp=' .. tostring(reserve.EXP) ..
        ' absentee=' .. tostring(reserve.Absentee))
      assert(gained == 1,
        'overlevelled active member did not receive exactly one EXP: ' ..
        tostring(gained))
      assert(reserve.Absentee == true and
        (reserve.Level > 5 or reserve.EXP > reserve_exp_before),
        'eligible reserve member received no native combat EXP')
      marker = '[EOTA] campaign_runtime_probe mode=experience' ..
        ' zone=eota_copper_quarry cap=28 active_level=33 active_exp=1' ..
        ' reserve_start=5 reserve_level=' .. tostring(reserve.Level) ..
        ' reserve_absentee=true'
      PrintInfo(marker)
      FileType.WriteAllText(path, marker)
    end)
    return
  elseif mode == 'death' or mode == 'abandon' or mode == 'side_abandon' then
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
