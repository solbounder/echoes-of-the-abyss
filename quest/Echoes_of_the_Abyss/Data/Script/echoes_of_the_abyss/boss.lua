local Campaign = require 'echoes_of_the_abyss.campaign'

local Boss = {}

local function story_boss_engine_probe()
  return _DIAG.DevMode == true and System ~= nil and System.Environment ~= nil and
    System.Environment.GetEnvironmentVariable(
      'EOTA_STORY_BOSS_ENGINE_PROBE') == '1'
end

local function current_entry(map_name, map)
  if _ZONE == nil then return nil end
  local entry = Campaign.Get(tostring(_ZONE.CurrentZoneID))
  if entry == nil or map == nil then return nil end
  local asset = tostring(map.AssetName or '')
  if asset == '' then
    asset = tostring(map_name or '')
  end
  if asset ~= entry.BossMap then return nil end
  return entry
end

local function each_enemy(map, callback)
  local count = 0
  for team_index = 0, map.MapTeams.Count - 1 do
    local team = map.MapTeams[team_index]
    for index = 0, team.Players.Count - 1 do
      count = count + 1
      callback(team.Players[index], count)
    end
    for index = 0, team.Guests.Count - 1 do
      count = count + 1
      callback(team.Guests[index], count)
    end
  end
  return count
end

local function scale_enemy(character, level)
  character.Level = level
  character:RefreshTraits()
  character:FullRestore()
  if character.Tactic ~= nil then character.Tactic:Initialize(character) end
  local data = LTBL(character)
  data.EOTA_CampaignBoss = true
end

function Boss.PrepareMap(map_name, map)
  local entry = current_entry(map_name, map)
  if entry == nil then return false end
  Campaign.MarkBossEncountered(entry.Id)

  -- Static boss maps carry their original arena geometry, teams, forms,
  -- movesets and tactics.  Their story callbacks are deliberately removed;
  -- the Quest lifecycle below is the sole completion authority.
  map.ScriptEvents:Clear()
  map.MapEffect.OnDeaths:Clear()
  map.AllyTeams:Clear()

  local resumed = map.Begun == true or tonumber(map.MapTurns) > 0
  local boss_level = Campaign.ResolveBossLevel(entry)
  local enemy_count = each_enemy(map, function(character)
    if not resumed then scale_enemy(character, boss_level) end
  end)
  assert(enemy_count > 0,
    'campaign boss map has no enemy team: ' .. tostring(entry.BossMap))

  map.MapEffect.OnDeaths:Add(
    RogueElements.Priority(-100),
    RogueEssence.Dungeon.SingleCharScriptEvent('EOTA_CampaignBossDeath'))
  EOTA.CampaignBossState = {
    ZoneId = entry.Id,
    BossMap = entry.BossMap,
    EnemyCount = enemy_count,
    Level = boss_level,
    TransitionScheduled = false,
    Resumed = resumed,
    StoryMapStartEligible = false,
    StoryMapStartHandled = false
  }
  -- Story may add a prelude, but it never owns boss preparation or the
  -- eventual segment result.  This also resets its per-map handoff guard.
  require('echoes_of_the_abyss.story').OnBossMapStart(entry, map)
  local attempt = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  if entry.Final == true and not resumed and attempt ~= nil and
      attempt.DungeonId == entry.Id and attempt.FirstClearEligible == true then
    -- Formation (-15), Fade (-10) and universal events (-5) remain untouched.
    -- The optional story event is deliberately last at priority 0.
    map.MapEffect.OnMapStarts:Add(RogueElements.Priority(0),
      RogueEssence.Dungeon.SingleCharScriptEvent('EOTA_StoryBossStart'))
    EOTA.CampaignBossState.StoryMapStartEligible = true
  end
  if not resumed then _DUNGEON:ResetTurns() end
  PrintInfo('[EOTA] campaign_boss_prepared zone=' .. entry.Id ..
    ' map=' .. entry.BossMap .. ' enemies=' .. tostring(enemy_count) ..
    ' level=' .. tostring(boss_level) .. ' resumed=' .. tostring(resumed) ..
    ' source_teams=true story_callbacks=false')
  return true
end

function Boss.RecordDeath(character)
  local state = EOTA.CampaignBossState
  if state == nil or character == nil then return false end
  local data = LTBL(character)
  if data.EOTA_CampaignBoss ~= true then return false end
  PrintInfo('[EOTA] campaign_boss_member_defeated zone=' .. state.ZoneId ..
    ' species=' .. tostring(character.BaseForm.Species))
  return true
end

local function alive_enemies(map)
  local alive = 0
  each_enemy(map, function(character)
    -- Wait for the death coroutine to finish; HP reaches zero earlier and can
    -- otherwise race a simultaneous player KO.
    if character.Dead ~= true then alive = alive + 1 end
  end)
  return alive
end

local function active_team_defeated(map)
  if map == nil or map.ActiveTeam == nil then return true end
  for index = 0, map.ActiveTeam.Players.Count - 1 do
    if map.ActiveTeam.Players[index].Dead ~= true then return false end
  end
  for index = 0, map.ActiveTeam.Guests.Count - 1 do
    if map.ActiveTeam.Guests[index].Dead ~= true then return false end
  end
  return true
end

function Boss.OnUpdate()
  local state = EOTA.CampaignBossState
  if state == nil or state.TransitionScheduled then return end
  local map = _ZONE ~= nil and _ZONE.CurrentMap or nil
  local entry = current_entry(map ~= nil and map.AssetName or '', map)
  if entry == nil or entry.Id ~= state.ZoneId then return end
  if alive_enemies(map) > 0 then return end
  if active_team_defeated(map) then
    PrintInfo('[EOTA] campaign_boss_victory_suppressed reason=simultaneous_ko' ..
      ' zone=' .. state.ZoneId)
    return
  end

  state.TransitionScheduled = true
  PrintInfo('[EOTA] campaign_boss_victory zone=' .. state.ZoneId ..
    ' enemies=' .. tostring(state.EnemyCount))
  local handed_off = require('echoes_of_the_abyss.story').OnBossVictory(
    entry, function()
      _GAME.SceneOutcome = _GAME:EndSegment(
        RogueEssence.Data.GameProgress.ResultType.Cleared)
    end)
  assert(handed_off == true, 'campaign boss story handoff was duplicated')
end

function Boss.OnStoryMapStart(user)
  local state = EOTA.CampaignBossState
  if user == nil or state == nil or not state.StoryMapStartEligible or
      state.StoryMapStartHandled then return false end
  local map = _ZONE ~= nil and _ZONE.CurrentMap or nil
  local entry = current_entry(map ~= nil and map.AssetName or '', map)
  if entry == nil or entry.Id ~= state.ZoneId then return false end
  state.StoryMapStartHandled = true
  local handled = require('echoes_of_the_abyss.story').OnBossMapStart(
    entry, map, user)
  if story_boss_engine_probe() then
    local StoryState = require 'echoes_of_the_abyss.story_state'
    assert(handled == true and state.Resumed == false and
      EOTA.StoryProbeRenderedCount == 3 and
      not StoryState.IsSeen('scene_s5'),
      'S5 engine map-start probe did not preserve its fresh/prelude contract')
    local marker = '[EOTA] story_boss_engine_verified map=' .. entry.BossMap ..
      ' target=' .. entry.Id ..
      ' fresh=true priority=0 rendered=3 seen=false actual=true'
    local path = System.Environment.GetEnvironmentVariable(
      'EOTA_STORY_BOSS_ENGINE_RESULT')
    assert(path ~= nil and path ~= '',
      'story boss engine result path is required')
    local FileType = luanet.import_type('System.IO.File')
    FileType.WriteAllText(path, marker)
    PrintInfo(marker)
  end
  return handled
end

return Boss
