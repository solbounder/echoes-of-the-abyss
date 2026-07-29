EOTA = {}

local reserve = { Absentee = true, EXP = 0 }
local new_recruit = { Absentee = true, EXP = 0 }
local active_team = {
  Players = { Count = 1 },
  Assembly = { Count = 2, [0] = reserve, [1] = new_recruit }
}
local active_character = {
  Dead = false,
  Level = 1,
  EXP = 0,
  BaseForm = { Species = 'hero' }
}
active_team.Players[0] = active_character
local enemy_team = {}
local xp_enabled = false

local attempt_module = {
  FindReserveMembers = function(team)
    assert(team == active_team)
    return { { Member = reserve, RosterIndex = 0 } }
  end
}
local level_before = 0
local level_after = 0
local throw_after = false
local level_cap_module = {
  Before = function(character)
    assert(character ~= nil)
    level_before = level_before + 1
    return true
  end,
  After = function(character)
    assert(character ~= nil)
    level_after = level_after + 1
    if throw_after then error('post-cap failure') end
    return true
  end
}
package.loaded['echoes_of_the_abyss.attempt'] = attempt_module
package.loaded['echoes_of_the_abyss.campaign'] = {
  Get = function(id)
    if string.sub(id, 1, 5) == 'eota_' then return { Id = id } end
    return nil
  end
}
package.loaded['echoes_of_the_abyss.level_cap'] = level_cap_module
package.loaded['echoes_of_the_abyss.special_skills'] = {
  TeamHas = function(_, id) return xp_enabled and id == 'xp_boost' end
}

local function new_events()
  local self = { Values = {} }
  function self:Add(priority, event)
    self.Values[priority] = self.Values[priority] or {}
    self.Values[priority][#self.Values[priority] + 1] = event
  end
  function self:GetCountAtPriority(priority)
    return self.Values[priority] ~= nil and #self.Values[priority] or 0
  end
  function self:Get(priority, index)
    return self.Values[priority][index + 1]
  end
  function self:RemoveAt(priority, index)
    table.remove(self.Values[priority], index + 1)
  end
  function self:Clear()
    self.Values = {}
  end
  return self
end

local function count_script(events, script)
  local count = 0
  for _, values in pairs(events.Values) do
    for index = 1, #values do
      if values[index].Script == script then count = count + 1 end
    end
  end
  return count
end

RogueElements = { Priority = function(value) return value end }
RogueEssence = {
  Dungeon = {
    SingleCharScriptEvent = function(script) return { Script = script } end,
    DungeonScene = { Instance = {
      ActiveTeam = active_team,
      GainedEXP = { Count = 1, [0] = 0 }
    } }
  }
}
_ZONE = { CurrentZoneID = 'eota_copper_quarry' }
_DUNGEON = { ActiveTeam = active_team }
_DATA = {
  Start = { MaxLevel = 100 },
  GetMonster = function() return { EXPTable = 'medium' } end,
  GetGrowth = function()
    return { EXPTable = setmetatable(
      { [0] = 0, [1] = 100, [2] = 300 },
      { __index = function(_, level) return level * 1000 end }) }
  end
}
SV = { EOTA = { Attempt = {
  Outcome = nil,
  ReserveEXP = { Percent = 50, Members = { {} } }
} } }

local Experience = require 'echoes_of_the_abyss.experience'
local events = new_events()
local map = { MapEffect = { OnDeaths = events } }
local cases = 0

-- An updated quicksave can contain the generator-owned pair. Attaching once
-- or repeatedly leaves exactly one canonical pair and preserves other events.
events:Add(5, { Script = 'EotaLevelCapBefore' })
events:Add(15, { Script = 'EotaLevelCapAfter' })
events:Add(5, { Script = 'UnrelatedDeathEvent' })
assert(Experience.Attach(map) == true)
assert(Experience.Attach(map) == true)
assert(count_script(events, 'EotaLevelCapBefore') == 0 and
  count_script(events, 'EotaLevelCapAfter') == 0 and
  count_script(events, 'EotaCombatExpBefore') == 1 and
  count_script(events, 'EotaCombatExpAfter') == 1 and
  count_script(events, 'UnrelatedDeathEvent') == 1)
cases = cases + 1

-- A hard interruption can serialize the temporary false flag without its
-- transient restore table. Map init repairs expedition-start reserves.
reserve.Absentee = false
EOTA.ReserveExpDeathSnapshot = nil
assert(Experience.Attach(map) == true and reserve.Absentee == true)
cases = cases + 1

-- Boss preparation clears OnDeaths; the central attach recreates the pair.
events:Clear()
events:Add(-100, { Script = 'EOTA_CampaignBossDeath' })
assert(Experience.Attach(map) == true and
  count_script(events, 'EotaCombatExpBefore') == 1 and
  count_script(events, 'EotaCombatExpAfter') == 1 and
  count_script(events, 'EOTA_CampaignBossDeath') == 1)
cases = cases + 1

local enemy = { Dead = true, MemberTeam = enemy_team }
local prepared, prepared_count = Experience.Before(enemy)
assert(prepared and prepared_count == 1 and reserve.Absentee == false and
  new_recruit.Absentee == true and level_before == 1)
reserve.EXP = reserve.EXP + 80 -- native priority-10 Assembly award
assert(Experience.After(enemy) == true and reserve.Absentee == true and
  reserve.EXP == 80 and level_after == 1)
cases = cases + 1

-- A cancelled queue can omit the post hook. The next pre hook repairs the
-- stale flag before preparing the new death.
Experience.Before(enemy)
assert(reserve.Absentee == false)
Experience.Before(enemy)
assert(reserve.Absentee == false)
local restored, restored_count = Experience.RestoreReserveEligibility()
assert(restored and restored_count == 1 and reserve.Absentee == true)
cases = cases + 1

-- Restore still happens if the level-cap post-processing itself fails.
Experience.Before(enemy)
throw_after = true
local ok, err = pcall(Experience.After, enemy)
throw_after = false
assert(ok == false and string.find(tostring(err), 'post-cap failure', 1, true) and
  reserve.Absentee == true)
cases = cases + 1

-- Level 0, terminal attempts and active-team deaths never expose reserves.
SV.EOTA.Attempt.ReserveEXP.Percent = 0
local zero = Experience.Before(enemy)
assert(zero == false and reserve.Absentee == true)
SV.EOTA.Attempt.ReserveEXP.Percent = 50
SV.EOTA.Attempt.Outcome = 'death'
local terminal = Experience.Before(enemy)
assert(terminal == false and reserve.Absentee == true)
SV.EOTA.Attempt.Outcome = nil
local active_death = { Dead = true, MemberTeam = active_team }
local active = Experience.Before(active_death)
assert(active == false and reserve.Absentee == true)
cases = cases + 1

-- XP Boost doubles the native delta for both active pending EXP and only the
-- expedition-eligible reserve snapshot.
SV.EOTA.Attempt.Outcome = nil
SV.EOTA.Attempt.ReserveEXP.Percent = 50
xp_enabled = true
RogueEssence.Dungeon.DungeonScene.Instance.GainedEXP[0] = 20
reserve.Level, reserve.EXP = 1, 0
reserve.BaseForm = { Species = 'reserve' }
Experience.Before(enemy)
RogueEssence.Dungeon.DungeonScene.Instance.GainedEXP[0] = 30
reserve.EXP = 20
assert(Experience.After(enemy) == true)
assert(RogueEssence.Dungeon.DungeonScene.Instance.GainedEXP[0] == 40 and
  reserve.Level == 1 and reserve.EXP == 40 and reserve.Absentee == true)
xp_enabled = false
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{"kind":"experience-v1",' ..
  '"schemaVersion":1,"cases":' .. tostring(cases) .. ',"passed":true}'
