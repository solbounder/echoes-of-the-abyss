local SpecialSkills = require 'echoes_of_the_abyss.special_skills'
local Effects = require 'echoes_of_the_abyss.special_skill_effects'

function SINGLE_CHAR_SCRIPT.EOTA_RecordDefeat(owner, owner_char, context, args)
  if context.User ~= nil then EOTA.Defeats.Record(context.User) end
end

function SINGLE_CHAR_SCRIPT.EOTA_CampaignBossDeath(owner, owner_char, context, args)
  if context.User ~= nil then EOTA.Boss.RecordDeath(context.User) end
end

function SINGLE_CHAR_SCRIPT.EOTA_StoryBossStart(owner, owner_char, context, args)
  if context.User ~= nil then EOTA.Boss.OnStoryMapStart(context.User) end
end

function SINGLE_CHAR_SCRIPT.EotaAwakeningMapStart(owner, owner_char, context, args)
  local character = context.User
  if character == nil or character.Dead or
      character:GetStatusEffect(EOTA.Awakening.STATUS_ID) == nil then return end
  if EOTA.Awakening.CanAwaken(character) then
    EOTA.Awakening.ApplyForm(character)
  elseif not EOTA.Awakening.IsTargetForm(character) then
    TASK:WaitTask(character:RemoveStatusEffect(
      EOTA.Awakening.STATUS_ID, false))
  end
end

function SINGLE_CHAR_SCRIPT.EotaAwakeningDeath(owner, owner_char, context, args)
  local character = context.User
  if character ~= nil and
      character:GetStatusEffect(EOTA.Awakening.STATUS_ID) ~= nil then
    TASK:WaitTask(character:RemoveStatusEffect(
      EOTA.Awakening.STATUS_ID, false))
  end
end

function SINGLE_CHAR_SCRIPT.EotaSpecialSkillsTurnStart(
    owner, owner_char, context, args)
  Effects.ClearRhythms(context ~= nil and context.User or nil)
end

function SINGLE_CHAR_SCRIPT.EotaSpecialSkillsTurnEndBefore(
    owner, owner_char, context, args)
  local character = context ~= nil and context.User or nil
  if character == nil or not SpecialSkills.IsActiveMember(character, _DUNGEON) then
    return
  end
  local runtime = Effects.Runtime(character)
  runtime.TurnEndHP = tonumber(character.HP) or 0
  runtime.TurnEndFullness = tonumber(character.Fullness) or 0
  if runtime.TurnEndFullness <= 0 and
      Effects.HasAura(character, 'notorious_fasting') then
    -- Priority 14/16 brackets only the native priority-15 hunger/regen pair.
    -- A positive temporary belly prevents lethal starvation; HP and belly are
    -- restored exactly afterward, so fasting grants neither damage nor regen.
    runtime.FastingBracket = true
    character.Fullness = math.max(1, tonumber(character.MaxFullness) or 1)
    character.FullnessRemainder = 0
  end
end

function SINGLE_CHAR_SCRIPT.EotaSpecialSkillsTurnEndAfter(
    owner, owner_char, context, args)
  local character = context ~= nil and context.User or nil
  local runtime = Effects.Runtime(character)
  if runtime == nil or runtime.TurnEndHP == nil then return end
  local before_hp = runtime.TurnEndHP
  local before_fullness = runtime.TurnEndFullness
  runtime.TurnEndHP = nil
  runtime.TurnEndFullness = nil
  if runtime.FastingBracket == true then
    runtime.FastingBracket = nil
    character.HP = before_hp
    character.Fullness = 0
    character.FullnessRemainder = 0
    return
  end
  Effects.NaturalRegenAfter(character, before_hp, before_fullness)
end

function SINGLE_CHAR_SCRIPT.EotaSpecialSkillsWalk(
    owner, owner_char, context, args)
  local character = context ~= nil and context.User or nil
  if character == nil or not Effects.CanAvoidTrap(character) then return end
  local map = _ZONE ~= nil and _ZONE.CurrentMap or nil
  local tile = map ~= nil and map:GetTile(character.CharLoc) or nil
  if tile == nil or tile.Effect == nil or tostring(tile.Effect.ID) == '' then
    return
  end
  local tile_data = _DATA:GetTile(tile.Effect.ID)
  if tile_data == nil or
      tile_data.StepType ~= RogueEssence.Data.TileData.TriggerType.Trap then
    return
  end
  TASK:WaitTask(PMDC.Dungeon.RemoveLocTrapEvent():Apply(
    owner, owner_char, context))
  _DUNGEON:LogMsg(STRINGS:FormatKey('MSG_EOTA_WARY_WALK',
    character:GetDisplayName(true)))
end
