local Campaign = require 'echoes_of_the_abyss.campaign'
local State = require 'echoes_of_the_abyss.state'

local Defeats = {}

local function collection_contains(collection, value)
  return collection ~= nil and collection:IndexOf(value) >= 0
end

local function is_campaign_map()
  return _ZONE ~= nil and Campaign.Get(tostring(_ZONE.CurrentZoneID)) ~= nil
end

function Defeats.Record(character)
  if character == nil or not is_campaign_map() then return false end
  local map = _ZONE.CurrentMap
  if character.MemberTeam == _DUNGEON.ActiveTeam or
      collection_contains(map.AllyTeams, character.MemberTeam) then
    return false
  end

  -- Character LuaData is serialized in normal PMDO quicksaves.  The flag is
  -- therefore stable across revive effects and Alt+F4 resume without keeping
  -- a second Quest-owned run envelope.
  local character_state = LTBL(character)
  character_state.EOTA_Affinity = character_state.EOTA_Affinity or {}
  if character_state.EOTA_Affinity.Counted == true then return false end
  character_state.EOTA_Affinity.Counted = true

  local species = tostring(character.BaseForm.Species)
  local total = State.RecordDefeatAffinity(species)
  PrintInfo('[EOTA] affinity_record species=' .. species ..
    ' total=' .. tostring(total) .. ' native_adventure=true')
  return true
end

function Defeats.Attach(map)
  if not is_campaign_map() then return false end
  map.MapEffect.OnDeaths:Add(
    RogueElements.Priority(-90),
    RogueEssence.Dungeon.SingleCharScriptEvent('EOTA_RecordDefeat'))
  return true
end

return Defeats
