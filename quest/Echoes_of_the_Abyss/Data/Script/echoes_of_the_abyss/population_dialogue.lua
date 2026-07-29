local PopulationDialogue = {}
local StoryState = require 'echoes_of_the_abyss.story_state'

-- These characters own functional town services.  The phase line is deliberately
-- transient: it reflects only the dungeon-derived campaign phase and never
-- creates per-NPC state or a second service callback.
PopulationDialogue.SERVICE_SPEAKERS = {
  'Xatu', 'Kecleon', 'Timburr', 'Duskull', 'Kangaskhan', 'Electivire',
  'Chatot', 'Audino', 'Spinda', 'Bidoof', 'Noctowl', 'Klefki', 'Kirlia',
  'Croagunk', 'Combee', 'Porygon2', 'Makuhita'
}
PopulationDialogue.SERVICE_SPEAKER_SET = {}
for _, name in ipairs(PopulationDialogue.SERVICE_SPEAKERS) do
  PopulationDialogue.SERVICE_SPEAKER_SET[name] = true
end

PopulationDialogue.NAMES = {
  'Visitor_Sentret', 'Visitor_Rattata', 'Visitor_Zigzagoon',
  'Builder_Machop', 'Builder_Geodude', 'Builder_Diglett',
  'Garden_Budew', 'Garden_Bellossom', 'Garden_Sunflora',
  'Resident_Marill', 'Resident_Skitty', 'Resident_Togetic'
}

PopulationDialogue.RESOURCE_KEYS = {
  'Ambient_Visitor_Sentret', 'Ambient_Sentret_Question',
  'Ambient_Sentret_Answer_Stories', 'Ambient_Sentret_Answer_Warmth',
  'Ambient_Sentret_Answer_Quiet', 'Ambient_Sentret_Response_Stories',
  'Ambient_Sentret_Response_Warmth', 'Ambient_Sentret_Response_Quiet'
}
for _, name in ipairs(PopulationDialogue.NAMES) do
  if name ~= 'Visitor_Sentret' then
    PopulationDialogue.RESOURCE_KEYS[#PopulationDialogue.RESOURCE_KEYS + 1] =
      'Ambient_' .. name
  end
end
for _, name in ipairs(PopulationDialogue.SERVICE_SPEAKERS) do
  for phase = 1, 4 do
    PopulationDialogue.RESOURCE_KEYS[#PopulationDialogue.RESOURCE_KEYS + 1] =
      'CampaignPhase_' .. name .. '_' .. tostring(phase)
  end
end

local function text(key, ...)
  return STRINGS:Format(STRINGS.MapStrings[key], ...)
end

function PopulationDialogue.ValidateResources()
  for _, key in ipairs(PopulationDialogue.RESOURCE_KEYS) do
    assert(type(STRINGS.MapStrings[key]) == 'string' and
      #STRINGS.MapStrings[key] >= 3,
      'missing ambient dialogue resource ' .. key)
  end
  return true
end

-- Call immediately before the service's existing functional greeting.  It does
-- not replace the service callback, mutate StoryState, or govern Celebi/Dusknoir.
function PopulationDialogue.ShowServicePhase(name, activator)
  assert(PopulationDialogue.SERVICE_SPEAKER_SET[name] == true,
    'unknown campaign service speaker ' .. tostring(name))
  local phase = StoryState.CampaignPhase()
  if phase < 1 then return false end
  phase = math.min(phase, 4)
  local npc = CH(name)
  assert(npc ~= nil, 'missing campaign service character ' .. tostring(name))
  if activator ~= nil then GROUND:CharTurnToChar(npc, activator) end
  if GROUND.CharSetEmote ~= nil then
    GROUND:CharSetEmote(npc,
      ({ 'happy', 'exclaim', 'question', 'glowing' })[phase], 1)
  end
  UI:SetSpeaker(npc)
  UI:WaitShowDialogue(text('CampaignPhase_' .. name .. '_' .. tostring(phase)))
  return true
end

function PopulationDialogue.Talk(name, activator)
  PopulationDialogue.ValidateResources()
  local npc = CH(name)
  assert(npc ~= nil, 'missing ambient character ' .. tostring(name))
  if activator ~= nil then GROUND:CharTurnToChar(npc, activator) end
  UI:SetSpeaker(npc)
  UI:WaitShowDialogue(text('Ambient_' .. name))
  if name ~= 'Visitor_Sentret' then return true end

  local choices = {
    { text('Ambient_Sentret_Answer_Stories'), true },
    { text('Ambient_Sentret_Answer_Warmth'), true },
    { text('Ambient_Sentret_Answer_Quiet'), true }
  }
  UI:BeginChoiceMenu(text('Ambient_Sentret_Question'), choices, 1, 3)
  UI:WaitForChoice()
  local result = UI:ChoiceResult()
  local response = ({
    'Ambient_Sentret_Response_Stories',
    'Ambient_Sentret_Response_Warmth',
    'Ambient_Sentret_Response_Quiet'
  })[result] or 'Ambient_Sentret_Response_Quiet'
  UI:SetSpeaker(npc)
  UI:WaitShowDialogue(text(response))
  return true
end

return PopulationDialogue
