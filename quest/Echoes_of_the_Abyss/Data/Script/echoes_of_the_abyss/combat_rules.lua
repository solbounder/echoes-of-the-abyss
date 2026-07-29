local CombatRules = {}

local PRIORITY = RogueElements.Priority(10)
local SCRIPT = 'EotaDisableFriendlyFire'
local AlignmentType = luanet.import_type('RogueEssence.Dungeon.Alignment')
local BasePowerStateType = luanet.import_type(
  'RogueEssence.Dungeon.BasePowerState')

local function remove_script(events)
  for index = events:GetCountAtPriority(PRIORITY) - 1, 0, -1 do
    local event = events:Get(PRIORITY, index)
    if event ~= nil and tostring(event.Script) == SCRIPT then
      events:RemoveAt(PRIORITY, index)
    end
  end
end

function CombatRules.Attach(map)
  if map == nil then return false end
  local events = map.MapEffect.OnActions
  remove_script(events)
  events:Add(PRIORITY, RogueEssence.Dungeon.BattleScriptEvent(SCRIPT))
  return true
end

function CombatRules.DisableFriendlyFire(owner, owner_char, context)
  if context == nil or context.User == nil or _DUNGEON == nil or
      context.User.MemberTeam ~= _DUNGEON.ActiveTeam then
    return false
  end
  -- Nontraitor covers all damaging skills. GapProber covers damaging linear
  -- actions, including thrown items. Running at priority 10 deliberately
  -- repairs a confusion TraitorEvent applied at the usual priority 0.
  TASK:WaitTask(PMDC.Dungeon.NontraitorEvent():Apply(
    owner, owner_char, context))
  TASK:WaitTask(PMDC.Dungeon.GapProberEvent():Apply(
    owner, owner_char, context))
  -- GapProber deliberately handles only LinearAction. ArcThrow items use a
  -- ThrowAction, so remove Friend explicitly for every damaging throw while
  -- preserving beneficial thrown items that have no BasePowerState.
  local base_power = context.Data ~= nil and
    context.Data.SkillStates ~= nil and
    context.Data.SkillStates:GetWithDefault(
      luanet.ctype(BasePowerStateType)) or nil
  if context.ActionType == RogueEssence.Dungeon.BattleActionType.Throw and
      base_power ~= nil then
    local friend = System.Convert.ToInt32(
      RogueEssence.Dungeon.Alignment.Friend)
    local function remove_friend(action)
      if action == nil then return end
      local alignments = System.Convert.ToInt32(action.TargetAlignments)
      action.TargetAlignments = luanet.enum(
        AlignmentType, alignments & (~friend))
    end
    remove_friend(context.HitboxAction)
    remove_friend(context.Explosion)
  end
  return true
end

return CombatRules
