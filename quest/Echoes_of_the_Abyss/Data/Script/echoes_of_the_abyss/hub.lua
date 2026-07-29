local Campaign = require 'echoes_of_the_abyss.campaign'
local Dialogue = require 'echoes_of_the_abyss.dialogue'
local Run = require 'echoes_of_the_abyss.run'
local State = require 'echoes_of_the_abyss.state'
local Story = require 'echoes_of_the_abyss.story'
local Salvage = require 'echoes_of_the_abyss.salvage'
local Team = require 'echoes_of_the_abyss.team'
local AbyssMap = require 'echoes_of_the_abyss.abyss_map'

local Hub = {}

local function text(key, ...)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing expedition resource ' .. tostring(key))
  return STRINGS:Format(value, ...)
end

function Hub.ShowGuide()
  Dialogue.SetSpeaker('xatu', 'neutral')
  local choices = {
    { Dialogue.Format('TownGuide_Menu_Overview'), true },
    { Dialogue.Format('TownGuide_Menu_Team'), true },
    { Dialogue.Format('TownGuide_Menu_Expeditions'), true },
    { Dialogue.Format('TownGuide_Menu_Facilities'), true },
    { STRINGS:FormatKey('MENU_CANCEL'), true }
  }
  UI:BeginChoiceMenu(Dialogue.Format('TownGuide_Menu_Title'), choices, 1, 5)
  UI:WaitForChoice()
  local choice = UI:ChoiceResult()
  local keys = {
    'TownGuide_Overview', 'TownGuide_Team',
    'TownGuide_Expeditions', 'TownGuide_Facilities'
  }
  if keys[choice] ~= nil then Dialogue.Show('xatu', 'neutral', keys[choice]) end
end

function Hub.UXProbeDetail()
  return ' campaign=linear persistent_progress=true stakes=progress' ..
    ' rewards=native relics=false'
end

local function ensure_first_dungeon()
  if Campaign.EnsureInitialUnlock() then
    GAME:GroundSave()
  end
end

local function dungeon_label(entry)
  local completion = Campaign.IsCompleted(entry.Id) and
    text('Expedition_Completed_Tag') or ''
  return text('Expedition_List_Entry', Campaign.ZoneName(entry.Id),
    tostring(entry.Level), completion)
end

local function open_legacy_dungeon_menu()
  State.AssertHubClean()
  ensure_first_dungeon()
  local entries = Campaign.UnlockedEntries()
  assert(#entries >= 1, 'campaign has no unlocked destination')
  local _, members = Team.GetSelection()
  local choices = {}
  for index = 1, #entries do
    choices[#choices + 1] = { dungeon_label(entries[index]), true }
  end
  choices[#choices + 1] = { STRINGS:FormatKey('MENU_CANCEL'), true }

  UI:ResetSpeaker()
  UI:BeginChoiceMenu(text('Expedition_Menu_Title'), choices, 1, #choices)
  UI:WaitForChoice()
  local choice = UI:ChoiceResult()
  local entry = entries[choice]
  if entry == nil then return false, 'cancelled' end

  local capacity = Salvage.GetCapacity(SV.EOTA.Meta.FacilityLevels.Bibarel)
  local capacity_text = capacity < 0 and text('Recovery_Unlimited') or
    tostring(capacity)
  UI:ChoiceMenuYesNo(text('Expedition_Confirm',
    Campaign.ZoneName(entry.Id), tostring(entry.Level), tostring(#members),
    capacity_text), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end

  PrintInfo('[EOTA] expedition_confirmed dungeon=' .. entry.Id ..
    ' team=' .. table.concat(members, ',') .. ' stakes=progress')
  Story.BeforeExpedition(entry.Id)
  SOUND:PlayBGM('', true)
  GAME:FadeOut(false, 20)
  Run.Start(entry.Id)
  return true, entry.Id
end

function Hub.OpenDungeonMenu(source)
  return AbyssMap.Open(source or 'gate')
end

-- Kept as an internal alias while existing Ground entities migrate from the
-- former roguelite wording to the campaign selector.
function Hub.OpenRunMenu(source)
  return Hub.OpenDungeonMenu(source)
end

return Hub
