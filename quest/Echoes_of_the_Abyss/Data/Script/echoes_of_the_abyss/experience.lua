local Attempt = require 'echoes_of_the_abyss.attempt'
local Campaign = require 'echoes_of_the_abyss.campaign'
local LevelCap = require 'echoes_of_the_abyss.level_cap'
local SpecialSkills = require 'echoes_of_the_abyss.special_skills'

local Experience = {}

local BEFORE_PRIORITY = RogueElements.Priority(5)
local AFTER_PRIORITY = RogueElements.Priority(15)
local BEFORE_SCRIPTS = {
  EotaLevelCapBefore = true,
  EotaCombatExpBefore = true
}
local AFTER_SCRIPTS = {
  EotaLevelCapAfter = true,
  EotaCombatExpAfter = true
}

local function is_campaign_map()
  return _ZONE ~= nil and Campaign.Get(tostring(_ZONE.CurrentZoneID)) ~= nil
end

local function active_attempt()
  local attempt = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  if attempt == nil or attempt.Outcome ~= nil or attempt.ReserveEXP == nil then
    return nil
  end
  return attempt
end

local function remove_scripts(events, priority, scripts)
  for index = events:GetCountAtPriority(priority) - 1, 0, -1 do
    local event = events:Get(priority, index)
    if event ~= nil and scripts[tostring(event.Script)] == true then
      events:RemoveAt(priority, index)
    end
  end
end

function Experience.RestoreReserveEligibility()
  local snapshot = EOTA.ReserveExpDeathSnapshot
  EOTA.ReserveExpDeathSnapshot = nil
  if snapshot == nil then return false, 0 end
  for index = 1, #snapshot.Members do
    local entry = snapshot.Members[index]
    entry.Member.Absentee = entry.Absentee
  end
  return true, #snapshot.Members
end

local function prepare_reserve_eligibility(character)
  local attempt = active_attempt()
  if character == nil or character.Dead ~= true or attempt == nil or
      attempt.ReserveEXP.Percent <= 0 then return false, 0 end
  if _DUNGEON ~= nil and character.MemberTeam == _DUNGEON.ActiveTeam then
    return false, 0
  end
  local scene = RogueEssence.Dungeon.DungeonScene.Instance
  local matches = Attempt.FindReserveMembers(scene.ActiveTeam)
  if #matches == 0 then return false, 0 end
  local snapshot = { Members = {} }
  EOTA.ReserveExpDeathSnapshot = snapshot
  for index = 1, #matches do
    local member = matches[index].Member
    snapshot.Members[#snapshot.Members + 1] = {
      Member = member,
      Absentee = member.Absentee
    }
    member.Absentee = false
  end
  return true, #snapshot.Members
end

local function normalize_reserve_eligibility()
  local attempt = active_attempt()
  if attempt == nil then return false, 0 end
  local scene = RogueEssence.Dungeon.DungeonScene.Instance
  if scene == nil or scene.ActiveTeam == nil then return false, 0 end
  local matches = Attempt.FindReserveMembers(scene.ActiveTeam)
  for index = 1, #matches do
    -- PrepAdventureStates defines every Assembly member as absent. Repair a
    -- false flag serialized by a hard interruption between the pre/post hooks.
    matches[index].Member.Absentee = true
  end
  return #matches > 0, #matches
end

local function pending_exp(list, index)
  if list == nil or index >= list.Count then return 0 end
  return tonumber(list[index]) or 0
end

local function total_exp(member)
  local monster = _DATA:GetMonster(member.BaseForm.Species)
  local growth = _DATA:GetGrowth(monster.EXPTable)
  return tonumber(growth.EXPTable[member.Level - 1]) +
    (tonumber(member.EXP) or 0), growth
end

local function add_total_exp(member, amount)
  if amount <= 0 or member.Level >= _DATA.Start.MaxLevel then return 0 end
  local before, growth = total_exp(member)
  local total = before + amount
  local level = tonumber(member.Level)
  while level < _DATA.Start.MaxLevel and
      tonumber(growth.EXPTable[level]) <= total do
    level = level + 1
  end
  member.Level = level
  if level >= _DATA.Start.MaxLevel then member.EXP = 0
  else member.EXP = total - tonumber(growth.EXPTable[level - 1]) end
  return amount
end

local function snapshot_xp_boost()
  EOTA.XPBoostDeathSnapshot = nil
  if _DUNGEON == nil or
      not SpecialSkills.TeamHas(_DUNGEON, 'xp_boost') then return false end
  local scene = RogueEssence.Dungeon.DungeonScene.Instance
  local snapshot = { Pending = {}, Reserves = {} }
  for index = 0, scene.ActiveTeam.Players.Count - 1 do
    snapshot.Pending[index + 1] = pending_exp(scene.GainedEXP, index)
  end
  for _, match in ipairs(Attempt.FindReserveMembers(scene.ActiveTeam)) do
    snapshot.Reserves[#snapshot.Reserves + 1] = {
      Member = match.Member,
      Total = total_exp(match.Member)
    }
  end
  EOTA.XPBoostDeathSnapshot = snapshot
  return true
end

local function apply_xp_boost()
  local snapshot = EOTA.XPBoostDeathSnapshot
  EOTA.XPBoostDeathSnapshot = nil
  if snapshot == nil then return false end
  local scene = RogueEssence.Dungeon.DungeonScene.Instance
  for index = 0, scene.ActiveTeam.Players.Count - 1 do
    local before = snapshot.Pending[index + 1] or 0
    local after = pending_exp(scene.GainedEXP, index)
    if after > before then scene.GainedEXP[index] = after + (after - before) end
  end
  for _, entry in ipairs(snapshot.Reserves) do
    local after = total_exp(entry.Member)
    if after > entry.Total then
      add_total_exp(entry.Member, after - entry.Total)
    end
  end
  return true
end

function Experience.Before(character)
  -- A cancelled or interrupted OnDeath queue can skip the post hook.
  Experience.RestoreReserveEligibility()
  LevelCap.Before(character)
  local prepared, count = prepare_reserve_eligibility(character)
  snapshot_xp_boost()
  return prepared, count
end

function Experience.After(character)
  local boosted, boost_err = pcall(apply_xp_boost)
  local ok, changed = pcall(LevelCap.After, character)
  Experience.RestoreReserveEligibility()
  if not boosted then error(boost_err) end
  if not ok then error(changed) end
  return changed
end

function Experience.Attach(map)
  Experience.RestoreReserveEligibility()
  EOTA.XPBoostDeathSnapshot = nil
  if map == nil or not is_campaign_map() then return false end
  normalize_reserve_eligibility()
  local events = map.MapEffect.OnDeaths
  -- Map init also runs for serialized quicksaves. Remove both the old
  -- generator-owned wrappers and this module's wrappers before adding one
  -- canonical pair.
  remove_scripts(events, BEFORE_PRIORITY, BEFORE_SCRIPTS)
  remove_scripts(events, AFTER_PRIORITY, AFTER_SCRIPTS)
  events:Add(BEFORE_PRIORITY,
    RogueEssence.Dungeon.SingleCharScriptEvent('EotaCombatExpBefore'))
  events:Add(AFTER_PRIORITY,
    RogueEssence.Dungeon.SingleCharScriptEvent('EotaCombatExpAfter'))
  return true
end

return Experience
