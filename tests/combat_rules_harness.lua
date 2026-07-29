luanet = {
  import_type = function(name) return name end,
  ctype = function(proxy) return proxy end,
  enum = function(_, value) return value end
}
System = {
  Convert = {
    ToInt32 = function(value) return tonumber(value) end
  }
}
RogueElements = { Priority = function(value) return value end }
RogueEssence = {
  Dungeon = {
    Alignment = { Self = 1, Friend = 2, Foe = 4 },
    BattleActionType = { Skill = 1, Throw = 2 }
  }
}
local function no_op_event()
  return { Apply = function() return nil end }
end
PMDC = { Dungeon = {
  NontraitorEvent = no_op_event,
  GapProberEvent = no_op_event
} }
TASK = { WaitTask = function() end }
_DUNGEON = { ActiveTeam = {} }

local CombatRules = require 'echoes_of_the_abyss.combat_rules'
local cases = 0

local function context(base_power, team)
  return {
    User = { MemberTeam = team },
    ActionType = RogueEssence.Dungeon.BattleActionType.Throw,
    Data = {
      SkillStates = {
        GetWithDefault = function()
          return base_power and { BasePower = 40 } or nil
        end
      }
    },
    HitboxAction = { TargetAlignments = 6 },
    Explosion = { TargetAlignments = 7 }
  }
end

local damaging = context(true, _DUNGEON.ActiveTeam)
assert(CombatRules.DisableFriendlyFire(nil, nil, damaging))
assert(damaging.HitboxAction.TargetAlignments == 4)
assert(damaging.Explosion.TargetAlignments == 5)
cases = cases + 1

local beneficial = context(false, _DUNGEON.ActiveTeam)
assert(CombatRules.DisableFriendlyFire(nil, nil, beneficial))
assert(beneficial.HitboxAction.TargetAlignments == 6)
assert(beneficial.Explosion.TargetAlignments == 7)
cases = cases + 1

local enemy = context(true, {})
assert(not CombatRules.DisableFriendlyFire(nil, nil, enemy))
assert(enemy.HitboxAction.TargetAlignments == 6)
assert(enemy.Explosion.TargetAlignments == 7)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":1,"kind":"combat-rules-v1","passed":true,"cases":' ..
  tostring(cases) .. '}'
