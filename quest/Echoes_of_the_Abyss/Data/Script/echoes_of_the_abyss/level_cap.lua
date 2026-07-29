local Campaign = require 'echoes_of_the_abyss.campaign'

local LevelCap = {}

local function current_entry()
  if _ZONE == nil then return nil end
  return Campaign.Get(tostring(_ZONE.CurrentZoneID))
end

function LevelCap.Current()
  local entry = current_entry()
  if entry == nil or entry.RouteKind ~= 'main' then return 0 end
  return Campaign.ResolveBossLevel(entry)
end

local function gained_exp()
  return RogueEssence.Dungeon.DungeonScene.Instance.GainedEXP
end

local function pending_exp(list, index)
  if list == nil or index >= list.Count then return 0 end
  return tonumber(list[index]) or 0
end

local function effective_level(character, pending, cap)
  local level = tonumber(character.Level)
  if level >= cap then return level end
  local monster = _DATA:GetMonster(character.BaseForm.Species)
  local growth = _DATA:GetGrowth(monster.EXPTable)
  local total = tonumber(character.EXP) + pending
  while level < cap and
      total >= growth:GetExpTo(character.Level, level + 1) do
    level = level + 1
  end
  return level
end

function LevelCap.Before(character)
  local cap = LevelCap.Current()
  if cap <= 0 or character == nil or character.Dead ~= true then
    EOTA.LevelCapDeathSnapshot = nil
    return false
  end
  local list = gained_exp()
  local team = RogueEssence.Dungeon.DungeonScene.Instance.ActiveTeam
  local snapshot = { Cap = cap, Pending = {}, Capped = {} }
  for index = 0, team.Players.Count - 1 do
    local before = pending_exp(list, index)
    snapshot.Pending[index + 1] = before
    snapshot.Capped[index + 1] =
      effective_level(team.Players[index], before, cap) >= cap
  end
  EOTA.LevelCapDeathSnapshot = snapshot
  return true
end

function LevelCap.After(character)
  local snapshot = EOTA.LevelCapDeathSnapshot
  EOTA.LevelCapDeathSnapshot = nil
  if snapshot == nil or character == nil then return false end
  local list = gained_exp()
  local team = RogueEssence.Dungeon.DungeonScene.Instance.ActiveTeam
  local changed = false
  for index = 0, team.Players.Count - 1 do
    local before = snapshot.Pending[index + 1] or 0
    local after = pending_exp(list, index)
    -- A positive delta proves the native HandoutExpEvent awarded this enemy.
    -- Replace only that active-member delta; Assembly EXP is a separate loop.
    if snapshot.Capped[index + 1] == true and after > before then
      list[index] = before + 1
      changed = true
    end
  end
  return changed
end

return LevelCap
