local Team = require 'echoes_of_the_abyss.team'
local Dialogue = require 'echoes_of_the_abyss.dialogue'

local TeamHouse = {}

TeamHouse.RESOURCE_KEYS = {
  'TeamHouse_Welcome', 'TeamHouse_Saved',
  'TeamBoard_Welcome', 'TeamBoard_Saved'
}

local function text(key, ...)
  return STRINGS:Format(STRINGS.MapStrings[key], ...)
end

function TeamHouse.ValidateResources(source)
  local prefix = source == 'board' and 'TeamBoard_' or 'TeamHouse_'
  for _, suffix in ipairs({ 'Welcome', 'Saved' }) do
    local key = prefix .. suffix
    assert(type(STRINGS.MapStrings[key]) == 'string' and
      #STRINGS.MapStrings[key] >= 5,
      'missing Team House resource ' .. key)
  end
  return true
end

function TeamHouse.Open(source)
  local selected = source == 'board' and 'board' or 'chatot'
  TeamHouse.ValidateResources(selected)
  local prefix = selected == 'board' and 'TeamBoard_' or 'TeamHouse_'
  if selected == 'board' then
    UI:ResetSpeaker()
  else
    Dialogue.SetSpeaker('chatot', 'welcome')
  end
  UI:WaitShowDialogue(text(prefix .. 'Welcome'))
  local changed = Team.OpenAssembly()
  if changed then
    if selected == 'board' then
      UI:ResetSpeaker()
    else
      Dialogue.SetSpeaker('chatot', 'proud')
    end
    UI:WaitShowDialogue(text(prefix .. 'Saved'))
  end
  return changed
end

return TeamHouse
