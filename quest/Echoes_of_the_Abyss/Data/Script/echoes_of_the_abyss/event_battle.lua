local Awakening = require 'echoes_of_the_abyss.awakening'
local CombatRules = require 'echoes_of_the_abyss.combat_rules'
local SpecialSkills = require 'echoes_of_the_abyss.special_skills'
local Effects = require 'echoes_of_the_abyss.special_skill_effects'

local BasePowerStateType = luanet.import_type(
  'RogueEssence.Dungeon.BasePowerState')
local RoomIndexStateType = luanet.import_type(
  'RogueEssence.Dungeon.EotaRoomIndexState')
local SteamrollStateType = luanet.import_type(
  'RogueEssence.Dungeon.EotaSteamrollState')
local DamageDealtType = luanet.import_type('PMDC.Dungeon.DamageDealt')
local FoodStateType = luanet.import_type('PMDC.Dungeon.EdibleState')

local function apply(effect, owner, owner_char, context)
  TASK:WaitTask(effect:Apply(owner, owner_char, context))
end

local function player_user(context, id)
  return context ~= nil and Effects.HasAura(context.User, id)
end

local function damaging(context)
  if context == nil or context.Data == nil or
      context.Data.SkillStates == nil then return false end
  return context.Data.SkillStates:GetWithDefault(
    luanet.ctype(BasePowerStateType)) ~= nil
end

local function hostile(user, target)
  return user ~= nil and target ~= nil and
    RogueEssence.Dungeon.DungeonScene.Instance:GetMatchup(user, target) ==
      RogueEssence.Dungeon.Alignment.Foe
end

local function damage_dealt(context)
  if context == nil or context.ContextStates == nil then return 0 end
  local state = context.ContextStates:GetWithDefault(
    luanet.ctype(DamageDealtType))
  return state ~= nil and (tonumber(state.Count) or 0) or 0
end

local function is_edible(item_id)
  if item_id == nil or tostring(item_id) == '' then return false end
  local item = _DATA:GetItem(tostring(item_id))
  return item ~= nil and item.ItemStates ~= nil and
    item.ItemStates:GetWithDefault(luanet.ctype(FoodStateType)) ~= nil
end

local function depleted_moves(team)
  local result = {}
  if team == nil then return result end
  local function collect(members)
    if members == nil then return end
    for char_index = 0, members.Count - 1 do
      local character = members[char_index]
      if not character.Dead then
        for slot = 0, character.Skills.Count - 1 do
          local skill = character.Skills[slot].Element
          if tostring(skill.SkillNum) ~= '' and tonumber(skill.Charges) <
              tonumber(_DATA:GetSkill(skill.SkillNum).BaseCharges) +
                tonumber(character.ChargeBoost) then
            result[#result + 1] = { Character = character, Slot = slot }
          end
        end
      end
    end
  end
  collect(team.Players)
  collect(team.Guests)
  return result
end

local function restore_pp_pouch(context)
  if context == nil or context.User == nil or context.Target == nil or
      tonumber(context.Target.HP) > 0 or
      not player_user(context, 'pp_pouch') or
      not hostile(context.User, context.Target) then
    return
  end
  local candidates = depleted_moves(_DUNGEON.ActiveTeam)
  if #candidates == 0 then return end
  local selected = candidates[_DATA.Save.Rand:Next(#candidates) + 1]
  TASK:WaitTask(selected.Character:RestoreCharges(
    selected.Slot, 5, true, true))
  _DUNGEON:LogMsg(STRINGS:FormatKey('MSG_EOTA_PP_POUCH',
    selected.Character:GetDisplayName(true)))
end

local function remove_event_type(events, priority, full_name)
  if events == nil then return end
  for index = events:GetCountAtPriority(priority) - 1, 0, -1 do
    local event = events:Get(priority, index)
    if event ~= nil and tostring(event:GetType().FullName) == full_name then
      events:RemoveAt(priority, index)
    end
  end
end

local function hostile_room_count(user)
  local map = _ZONE ~= nil and _ZONE.CurrentMap or nil
  if map == nil or user == nil or map.MapTeams == nil then return 0 end
  local user_tile = map:GetTile(user.CharLoc)
  local user_room = user_tile ~= nil and user_tile.Effect ~= nil and
    user_tile.Effect.TileStates:GetWithDefault(
      luanet.ctype(RoomIndexStateType)) or nil
  if user_room == nil then return 0 end
  local count = 0
  for team_index = 0, map.MapTeams.Count - 1 do
    local team = map.MapTeams[team_index]
    for char_index = 0, team.Players.Count - 1 do
      local candidate = team.Players[char_index]
      if not candidate.Dead and hostile(user, candidate) then
        local tile = map:GetTile(candidate.CharLoc)
        local room = tile ~= nil and tile.Effect ~= nil and
          tile.Effect.TileStates:GetWithDefault(
            luanet.ctype(RoomIndexStateType)) or nil
        if room ~= nil and tonumber(room.Room) == tonumber(user_room.Room) then
          count = count + 1
        end
      end
    end
  end
  return count
end

function BATTLE_SCRIPT.EotaSpecialSkillsBeforeAction(
    owner, owner_char, context, args)
  if player_user(context, 'rapid_bulls_eyes') and
      context.ActionType == RogueEssence.Dungeon.BattleActionType.Skill and
      tonumber(context.Strikes) > 1 then
    context.Data.HitRate = -1
  end
  if player_user(context, 'steamroll') and
      context.ActionType == RogueEssence.Dungeon.BattleActionType.Skill and
      damaging(context) then
    context.Data.SkillStates:Set(SteamrollStateType())
  end
  if not player_user(context, 'thrown_item_boost') or
      context.ActionType ~= RogueEssence.Dungeon.BattleActionType.Throw then
    return
  end
  -- Catchability is injected by PreThrowEvent at priority -5.  Removing only
  -- those two adapters makes the original item effect/damage execute normally.
  local priority = RogueElements.Priority(-5)
  remove_event_type(context.Data.BeforeHits, priority,
    'PMDC.Dungeon.CatchableEvent')
  remove_event_type(context.Data.BeforeExplosions, priority,
    'PMDC.Dungeon.CatchItemSplashEvent')
end

function BATTLE_SCRIPT.EotaSpecialSkillsItemSnapshot(
    owner, owner_char, context, args)
  if context == nil or context.Target == nil or context.Item == nil or
      context.ActionType ~= RogueEssence.Dungeon.BattleActionType.Item and
        context.ActionType ~= RogueEssence.Dungeon.BattleActionType.Throw or
      not Effects.HasAura(context.Target, 'notorious_restoration') and
      not Effects.HasAura(context.Target, 'small_stomach') then
    return
  end
  Effects.SnapshotItem(context, context.Target)
end

function BATTLE_SCRIPT.EotaSpecialSkillsBeforeHit(
    owner, owner_char, context, args)
  if context == nil or context.Target == nil then return end

  if player_user(context, 'brawl') and
      context.ActionType == RogueEssence.Dungeon.BattleActionType.Skill and
      damaging(context) then
    local numerator, denominator =
      Effects.BrawlMultiplier(hostile_room_count(context.User))
    apply(PMDC.Dungeon.MultiplyDamageEvent(numerator, denominator),
      owner, owner_char, context)
  end

  if player_user(context, 'thrown_item_boost') and
      context.ActionType == RogueEssence.Dungeon.BattleActionType.Throw and
      damaging(context) then
    local numerator, denominator =
      Effects.DamageMultiplier('thrown_item_boost')
    apply(PMDC.Dungeon.MultiplyDamageEvent(numerator, denominator),
      owner, owner_char, context)
  end

  if Effects.HasAura(context.Target, 'blast_control') then
    apply(PMDC.Dungeon.BlastProofEvent(0, 1, 2, false),
      owner, context.Target, context)
  end

  if hostile(context.User, context.Target) and
      Effects.DefensiveRhythmActive(context.Target) and damaging(context) then
    local numerator, denominator =
      Effects.DamageMultiplier('defensive_rhythm')
    apply(PMDC.Dungeon.MultiplyDamageEvent(numerator, denominator),
      owner, context.Target, context)
  end
  if hostile(context.User, context.Target) and
      Effects.EvasiveRhythmActive(context.Target) then
    local numerator, denominator =
      Effects.AccuracyMultiplier('evasive_rhythm')
    apply(PMDC.Dungeon.MultiplyAccuracyEvent(numerator, denominator),
      owner, context.Target, context)
  end
end

function BATTLE_SCRIPT.EotaSpecialSkillsHit(owner, owner_char, context, args)
  if context == nil or context.Target == nil then return end

  if hostile(context.User, context.Target) and damage_dealt(context) > 0 then
    Effects.ActivateRhythms(context.Target)
  end
  restore_pp_pouch(context)

  local snapshot = Effects.TakeItemSnapshot(context)
  if snapshot == nil or snapshot.Character ~= context.Target then return end
  local hp_before = snapshot.HP
  local belly_before = snapshot.Belly
  if Effects.HasAura(context.Target, 'notorious_restoration') then
    local hp_delta = math.max(0, (tonumber(context.Target.HP) or 0) - hp_before)
    local belly_delta =
      math.max(0, (tonumber(context.Target.Fullness) or 0) - belly_before)
    context.Target.HP = math.min(tonumber(context.Target.MaxHP),
      tonumber(context.Target.HP) + Effects.RestorationBonus(hp_delta))
    context.Target.Fullness = math.min(tonumber(context.Target.MaxFullness),
      tonumber(context.Target.Fullness) +
        Effects.RestorationBonus(belly_delta))
  end
  if Effects.HasAura(context.Target, 'small_stomach') and
      is_edible(context.Item.ID) then
    context.Target.Fullness = context.Target.MaxFullness
    context.Target.FullnessRemainder = 0
  end
end

function BATTLE_SCRIPT.EotaSpecialSkillsAfterAction(
    owner, owner_char, context, args)
  if context == nil or not player_user(context, 'squeeze_out') or
      context.ActionType ~= RogueEssence.Dungeon.BattleActionType.Skill then
    return
  end
  local slot = tonumber(context.UsageSlot) or -1
  if slot < 0 or slot >= context.User.Skills.Count or
      tostring(context.SkillUsedUp.Skill or '') == '' or
      not Effects.CanSqueezeOut(context.User) then
    return
  end
  TASK:WaitTask(context.User:RestoreCharges(slot, 1, true, true))
  context.SkillUsedUp.Skill = ''
  _DUNGEON:LogMsg(STRINGS:FormatKey('MSG_EOTA_SQUEEZE_OUT',
    context.User:GetDisplayName(true)))
end

function BATTLE_SCRIPT.EotaConsumeSpecialGummi(
    owner, owner_char, context, args)
  if context == nil or context.Target == nil or context.Item == nil or
      not SpecialSkills.IsGummi(context.Item.ID) or
      not SpecialSkills.IsActivePlayer(context.Target, _DUNGEON) then
    return
  end
  local result = SpecialSkills.Feed(context.Target, context.Item.ID)
  if result.StatGain > 0 then
    _DUNGEON:LogMsg(STRINGS:FormatKey('MSG_EOTA_GUMMI_STAT',
      context.Target:GetDisplayName(true),
      STRINGS:FormatKey(result.StatNameKey), tostring(result.StatGain)))
  end
  if result.SkillId ~= nil then
    local definition = SpecialSkills.Definition(result.SkillId)
    local message = result.LearnedNew and 'MSG_EOTA_GUMMI_SKILL_LEARNED' or
      'MSG_EOTA_GUMMI_SKILL_DUPLICATE'
    _DUNGEON:LogMsg(STRINGS:FormatKey(message,
      context.Target:GetDisplayName(true),
      STRINGS:FormatKey(definition.NameKey)))
  end
end

function BATTLE_SCRIPT.EotaApplyAwakening(owner, owner_char, context, args)
  if context.Target == nil or not Awakening.CanAwaken(context.Target) then
    _DUNGEON:LogMsg(STRINGS:FormatKey('MSG_NOTHING_HAPPENED'))
    return
  end
  local status = RogueEssence.Dungeon.StatusEffect(Awakening.STATUS_ID)
  status:LoadFromData()
  TASK:WaitTask(context.Target:AddStatusEffect(context.User, status, true))
end

function BATTLE_SCRIPT.EotaDisableFriendlyFire(owner, owner_char, context, args)
  CombatRules.DisableFriendlyFire(owner, owner_char, context)
end
