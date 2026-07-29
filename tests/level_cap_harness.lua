PrintInfo = function() end
EOTA = {}
_ZONE = { CurrentZoneID = 'eota_bramble_woods' }

local gained = { Count = 2, [0] = 0, [1] = 0 }
local player = {
  Level = 6, EXP = 0, Dead = false,
  BaseForm = { Species = 'phantump' }
}
local partner = {
  Level = 6, EXP = 0, Dead = false,
  BaseForm = { Species = 'numel' }
}
local assembly = { Level = 7, EXP = 777 }
local team = { Players = { Count = 2, [0] = player, [1] = partner },
  Assembly = { Count = 1, [0] = assembly } }

RogueEssence = {
  Data = { GameProgress = { UnlockState = {
    None = 0, Unlocked = 1, Completed = 2
  } } },
  Dungeon = { DungeonScene = { Instance = {
    GainedEXP = gained, ActiveTeam = team
  } } }
}
_DATA = {
  GetMonster = function() return { EXPTable = 'medium' } end,
  GetGrowth = function()
    return { GetExpTo = function(_, base_level, target_level)
      return (target_level - base_level) * 100
    end }
  end
}

local LevelCap = require 'echoes_of_the_abyss.level_cap'
local Campaign = require 'echoes_of_the_abyss.campaign'
local cases = 0

local expected_caps = { 7, 18, 23, 28, 33, 38, 43, 53, 63, 73, 83, 93, 100 }
for index = 1, #Campaign.DUNGEONS do
  assert(Campaign.ResolveBossLevel(Campaign.DUNGEONS[index]) ==
    expected_caps[index])
end
cases = cases + 1

local enemy = { Dead = true }

-- Below the boss cap, the native award is preserved exactly.
player.Level, player.EXP, partner.Level, partner.EXP = 6, 0, 6, 0
gained[0], gained[1] = 0, 0
assert(LevelCap.Before(enemy) == true)
gained[0], gained[1] = 50, 45
assert(LevelCap.After(enemy) == false and gained[0] == 50 and gained[1] == 45)
cases = cases + 1

-- At and above the cap, one defeated enemy yields exactly one active EXP.
for _, level in ipairs({ 7, 8 }) do
  player.Level, player.EXP, partner.Level, partner.EXP = level, 0, level, 0
  gained[0], gained[1] = 0, 0
  assert(LevelCap.Before(enemy) == true)
  gained[0], gained[1] = 63, 61
  assert(LevelCap.After(enemy) == true and gained[0] == 1 and gained[1] == 1)
  cases = cases + 1
end

-- Multiple deaths remain one EXP each, even before the batch is paid out.
player.Level, player.EXP, partner.Level, partner.EXP = 7, 0, 7, 0
gained[0], gained[1] = 0, 0
LevelCap.Before(enemy); gained[0], gained[1] = 70, 60; LevelCap.After(enemy)
LevelCap.Before(enemy)
gained[0], gained[1] = gained[0] + 70, gained[1] + 60
LevelCap.After(enemy)
assert(gained[0] == 2 and gained[1] == 2)
cases = cases + 1

-- The first kill that reaches the cap is normal; later kills are one EXP.
player.Level, player.EXP, partner.Level, partner.EXP = 6, 90, 6, 0
gained[0], gained[1] = 0, 0
LevelCap.Before(enemy); gained[0], gained[1] = 20, 20; LevelCap.After(enemy)
assert(gained[0] == 20)
LevelCap.Before(enemy); gained[0], gained[1] = 40, 40; LevelCap.After(enemy)
assert(gained[0] == 21)
cases = cases + 1

-- Copper Quarry caps only the overleveled member; the level-27 partner keeps
-- the native award and reserve members are independent of story caps.
_ZONE.CurrentZoneID = 'eota_copper_quarry'
player.Level, player.EXP, partner.Level, partner.EXP = 33, 0, 27, 0
gained[0], gained[1] = 0, 0
assert(LevelCap.Current() == 28 and LevelCap.Before(enemy) == true)
gained[0], gained[1] = 84, 84
assert(LevelCap.After(enemy) == true and gained[0] == 1 and gained[1] == 84 and
  assembly.Level == 7 and assembly.EXP == 777)
cases = cases + 1

-- No native award means the wrapper cannot invent EXP.
_ZONE.CurrentZoneID = 'eota_bramble_woods'
player.Level, player.EXP, partner.Level, partner.EXP = 7, 0, 7, 0
gained[0], gained[1] = 0, 0
LevelCap.Before(enemy)
assert(LevelCap.After(enemy) == false and gained[0] == 0 and gained[1] == 0)
cases = cases + 1

-- Secret routes do not inherit a main-story cap, and Assembly is untouched.
_ZONE.CurrentZoneID = 'eota_tiny_tunnel'
player.Level, player.EXP, partner.Level, partner.EXP = 99, 0, 99, 0
gained[0], gained[1] = 0, 0
assert(LevelCap.Current() == 0 and LevelCap.Before(enemy) == false)
gained[0], gained[1] = 90, 90
assert(LevelCap.After(enemy) == false and gained[0] == 90 and gained[1] == 90 and
  assembly.Level == 7 and assembly.EXP == 777)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{"kind":"level-cap-v1",' ..
  '"schemaVersion":1,"cases":' .. tostring(cases) .. ',"passed":true}'
