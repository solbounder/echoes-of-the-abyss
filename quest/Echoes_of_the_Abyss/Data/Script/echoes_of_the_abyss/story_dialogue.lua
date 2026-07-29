local Dialogue = require 'echoes_of_the_abyss.dialogue'

local StoryDialogue = {}

StoryDialogue.RESOURCE_KEYS = {}
local function add_key(key)
  StoryDialogue.RESOURCE_KEYS[#StoryDialogue.RESOURCE_KEYS + 1] = key
end
local function add_range(prefix, count)
  for index = 1, count do add_key(prefix .. '_' .. string.format('%03d', index)) end
end

add_key('EOTA_STORY_WATCH_PROMPT')
add_key('EOTA_STORY_REVIEW_TITLE')
add_key('EOTA_STORY_SPEAKER_CELEBI')
add_key('EOTA_STORY_SPEAKER_GUILDMASTER')
for _, suffix in ipairs({ 'TITLE', 'OPTION', 'INTRO', 'S1', 'O4', 'O5',
    'O6', 'S3', 'O8', 'O9', 'O10', 'O11', 'O12', 'S4', 'S5', 'S6' }) do
  add_key('EOTA_STORY_MEMORY_' .. suffix)
end
add_range('EOTA_STORY_S1B', 5)
add_range('EOTA_STORY_S3_ARENA', 3)
add_range('EOTA_STORY_S3_FIRE', 8)
add_range('EOTA_STORY_O4', 10)
add_range('EOTA_STORY_O5', 10)
add_range('EOTA_STORY_O6', 10)
add_range('EOTA_STORY_O8', 10)
add_range('EOTA_STORY_O9', 11)
add_range('EOTA_STORY_O10', 10)
add_range('EOTA_STORY_O11', 13)
add_key('EOTA_STORY_O11_QUESTION')
for index = 1, 3 do
  add_key('EOTA_STORY_O11_ANSWER_' .. tostring(index))
  add_key('EOTA_STORY_O11_REPLY_' .. tostring(index))
end
add_range('EOTA_STORY_O12', 10)
add_range('EOTA_STORY_S4', 13)
add_range('EOTA_STORY_S5_PRE', 3)
add_range('EOTA_STORY_S5_POST', 9)
add_range('EOTA_STORY_S6', 11)
add_range('EOTA_STORY_S6_DUSKULL', 2)
for index = 1, 13 do
  add_key(string.format('EOTA_CELEBI_GUIDE_%02d', index))
  add_key(string.format('EOTA_CELEBI_CLEAR_%02d', index))
end
add_key('EOTA_CELEBI_GUIDE_13_REVEALED')
add_key('EOTA_CELEBI_GUIDE_POSTGAME')
for phase = 0, 4 do
  for line = 1, 4 do
    add_key('EOTA_DUSKNOIR_AMBIENT_' .. tostring(phase) .. '_' .. tostring(line))
  end
end

local function text(key, ...)
  local value = STRINGS:FormatKey(key, ...)
  assert(type(value) == 'string' and value ~= '',
    'missing quest-global story resource ' .. tostring(key))
  return value
end

local function probe_auto_dismiss()
  if _DIAG.DevMode ~= true or System == nil or System.Environment == nil then
    return false
  end
  return System.Environment.GetEnvironmentVariable('EOTA_STORY_ENGINE_PROBE') == '1' or
    System.Environment.GetEnvironmentVariable('EOTA_STORY_BOSS_ENGINE_PROBE') == '1' or
    System.Environment.GetEnvironmentVariable('EOTA_ABYSS_STORY_RUNTIME_PROBE') == '1'
end

local function wait_dialogue(value)
  if not probe_auto_dismiss() then
    UI:WaitShowDialogue(value)
    return
  end
  UI:SetAutoFinish(true)
  local closer = TASK:BranchCoroutine(function()
    GAME:WaitFrames(2)
    _MENU:RemoveMenu()
  end)
  UI:WaitShowDialogue(value)
  TASK:JoinCoroutines({ closer })
  UI:SetAutoFinish(false)
  EOTA.StoryProbeRenderedCount = (EOTA.StoryProbeRenderedCount or 0) + 1
end

function StoryDialogue.Show(speaker, emotion, key, ...)
  if speaker == nil then
    UI:ResetSpeaker(false)
  elseif speaker == 'celebi' then
    UI:SetSpeaker(text('EOTA_STORY_SPEAKER_CELEBI'), true,
      'celebi', 0, 'normal', Gender.Unknown)
    UI:SetSpeakerEmotion(emotion or 'Normal', false)
  elseif speaker == 'guildmaster' then
    UI:SetSpeaker(text('EOTA_STORY_SPEAKER_GUILDMASTER'), true,
      'dragonite', 0, 'normal', Gender.Unknown)
    UI:SetSpeakerEmotion(emotion or 'Normal', false)
  else
    Dialogue.SetSpeaker(speaker, emotion)
  end
  wait_dialogue(text(key, ...))
end

function StoryDialogue.RenderKey(key, ...)
  UI:ResetSpeaker(false)
  wait_dialogue(text(key, ...))
end

function StoryDialogue.RenderText(value)
  assert(type(value) == 'string' and value ~= '',
    'story runtime probe received empty rendered text')
  UI:ResetSpeaker(false)
  wait_dialogue(value)
end

function StoryDialogue.Choose(key, choices, default_choice)
  local labels = {}
  for index = 1, #choices do labels[index] = { text(choices[index]), true } end
  UI:BeginChoiceMenu(text(key), labels, default_choice or 1, #labels)
  UI:WaitForChoice()
  return UI:ChoiceResult()
end

function StoryDialogue.ShouldWatch()
  if _DIAG.DevMode == true and EOTA.StoryAutomationChoice ~= nil then
    return EOTA.StoryAutomationChoice ~= 'skip'
  end
  UI:ChoiceMenuYesNo(text('EOTA_STORY_WATCH_PROMPT'), true)
  UI:WaitForChoice()
  return UI:ChoiceResult() == true
end

function StoryDialogue.Reset()
  UI:SetAutoFinish(false)
  UI:ResetSpeaker()
end

return StoryDialogue
