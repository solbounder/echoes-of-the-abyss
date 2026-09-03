local State = require 'echoes_of_the_abyss.state'
local Story = require 'echoes_of_the_abyss.story'
local StoryState = require 'echoes_of_the_abyss.story_state'
local Dialogue = require 'echoes_of_the_abyss.dialogue'
local Hub = require 'echoes_of_the_abyss.hub'
local Intro = require 'echoes_of_the_abyss.intro'
local RecruitmentMenu = require 'echoes_of_the_abyss.recruitment_menu'
local Shop = require 'echoes_of_the_abyss.shop'
local Town = require 'echoes_of_the_abyss.town'
local Facilities = require 'echoes_of_the_abyss.facilities'
local Construction = require 'echoes_of_the_abyss.construction'
local FacilityUpgradeMenu = require 'echoes_of_the_abyss.facility_upgrade_menu'
local Recovery = require 'echoes_of_the_abyss.recovery'

local TownHub = {}

TownHub.STORY_MEMORY_DEFINITIONS = {
  { Id = 'scene_s1', Key = 'EOTA_STORY_MEMORY_S1' },
  { Id = 'outline_o4', Key = 'EOTA_STORY_MEMORY_O4' },
  { Id = 'outline_o5', Key = 'EOTA_STORY_MEMORY_O5' },
  { Id = 'outline_o6', Key = 'EOTA_STORY_MEMORY_O6' },
  { Id = 'scene_s3', Key = 'EOTA_STORY_MEMORY_S3' },
  { Id = 'outline_o8', Key = 'EOTA_STORY_MEMORY_O8' },
  { Id = 'outline_o9', Key = 'EOTA_STORY_MEMORY_O9' },
  { Id = 'outline_o10', Key = 'EOTA_STORY_MEMORY_O10' },
  { Id = 'outline_o11', Key = 'EOTA_STORY_MEMORY_O11' },
  { Id = 'outline_o12', Key = 'EOTA_STORY_MEMORY_O12' },
  { Id = 'scene_s4', Key = 'EOTA_STORY_MEMORY_S4' },
  { Id = 'scene_s5', Key = 'EOTA_STORY_MEMORY_S5' },
  { Id = 'scene_s6', Key = 'EOTA_STORY_MEMORY_S6' }
}

TownHub.RESOURCE_KEYS = {
  'Xatu_Menu_Title', 'Kecleon_Welcome', 'Xatu_Menu_Explain',
  'Xatu_Menu_TownGuide', 'Xatu_Menu_ReplayIntro', 'Town_Sign_Text',
  'Timburr_Menu_Title', 'Timburr_Status', 'Timburr_Rank_Option',
  'Timburr_Buy_Token_Option', 'Timburr_Facilities_Option',
  'Town_Rank_Confirm', 'Town_Rank_Max', 'Town_Tokens_Required',
  'Town_Token_Buy_Confirm', 'Town_Token_Bought', 'Town_Money_Required',
  'Facility_Upgrade_Title',
  'Facility_Upgrade_Confirm', 'Facility_Upgrade_Complete',
  'Facility_Upgrade_Rank_Required', 'Facility_Upgrade_Max',
  'Construction_Queued', 'Construction_Development_Required',
  'Construction_One_Token', 'Construction_Complete', 'Plot_Not_Built',
  'Facility_Name_Bibarel',
  'Town_Rank_1', 'Town_Rank_2', 'Town_Rank_3', 'Town_Rank_4', 'Town_Rank_5',
  'Plot_Bank', 'Plot_Storage', 'Plot_Training', 'Plot_Audino', 'Plot_Cafe'
}

TownHub.SHOP_TEXT_KEYS = {
  'MenuTitle', 'Buy', 'Sell', 'Refresh', 'Explain', 'Exit',
  'StockEmpty', 'InsufficientFunds', 'BagFull', 'BuyConfirm',
  'BuyComplete', 'BagEmpty', 'SellConfirm', 'SellComplete',
  'RefreshConfirm', 'RefreshComplete', 'Goodbye',
  'Explain_Stock', 'Explain_Refresh', 'Explain_Reset'
}

for index = 1, #TownHub.SHOP_TEXT_KEYS do
  TownHub.RESOURCE_KEYS[#TownHub.RESOURCE_KEYS + 1] =
    'Shop_' .. TownHub.SHOP_TEXT_KEYS[index]
end

local function text(key, ...)
  return STRINGS:Format(STRINGS.MapStrings[key], ...)
end

function TownHub.ValidateResources()
  for index = 1, #TownHub.RESOURCE_KEYS do
    local key = TownHub.RESOURCE_KEYS[index]
    assert(type(STRINGS.MapStrings[key]) == 'string' and
      #STRINGS.MapStrings[key] >= 3,
      'missing Echohaven town resource ' .. key)
  end
  return true
end

local function show_xatu_memories(automated_memory, auto_dismiss)
  local memories = {
    { STRINGS:FormatKey('EOTA_STORY_MEMORY_INTRO'), true }
  }
  local replay_ids = {}
  for _, definition in ipairs(TownHub.STORY_MEMORY_DEFINITIONS) do
    if StoryState.IsSeen(definition.Id) then
      memories[#memories + 1] = {
        STRINGS:FormatKey(definition.Key), true
      }
      replay_ids[#replay_ids + 1] = definition.Id
    end
  end
  memories[#memories + 1] = { STRINGS:FormatKey('MENU_CANCEL'), true }
  local memory = automated_memory
  if memory == nil then
    UI:BeginChoiceMenu(STRINGS:FormatKey('EOTA_STORY_MEMORY_TITLE'),
      memories, 1, #memories)
    UI:WaitForChoice()
    memory = UI:ChoiceResult()
  end
  if memory == 1 then Intro.Replay(auto_dismiss == true)
  elseif replay_ids[memory - 1] ~= nil then
    Story.Replay(replay_ids[memory - 1])
  end
  return memory
end

function TownHub.ShowStoryReview()
  while true do
    local choices = {}
    for _, definition in ipairs(TownHub.STORY_MEMORY_DEFINITIONS) do
      choices[#choices + 1] = {
        STRINGS:FormatKey(definition.Key), true
      }
    end
    choices[#choices + 1] = { STRINGS:FormatKey('MENU_CANCEL'), true }
    UI:BeginChoiceMenu(STRINGS:FormatKey('EOTA_STORY_REVIEW_TITLE'),
      choices, 1, #choices)
    UI:WaitForChoice()
    local selected = UI:ChoiceResult()
    local definition = TownHub.STORY_MEMORY_DEFINITIONS[selected]
    if definition == nil then break end
    Story.Replay(definition.Id)
  end
  PrintInfo('[EOTA] story_review_complete state_mutated=false')
end

function TownHub.HandleXatuChoice(choice, automated_memory, auto_dismiss)
  if choice == 1 then
    RecruitmentMenu.Pull(1)
  elseif choice == 2 then
    RecruitmentMenu.Pull(5)
  elseif choice == 3 then
    Dialogue.Show('xatu', 'neutral', 'Xatu_Recruitment_Explanation')
    Dialogue.Show('xatu', 'omen', 'Xatu_Recruitment_Affinity_Short')
    Dialogue.Show('xatu', 'warm', 'Xatu_Recruitment_Guarantee')
  elseif choice == 4 then
    RecruitmentMenu.ShowOdds()
  elseif choice == 5 then
    Hub.ShowGuide()
  elseif choice == 6 then
    return show_xatu_memories(automated_memory, auto_dismiss)
  elseif choice == 7 then
    return RecruitmentMenu.ShowPreview()
  end
  return choice
end

function TownHub.ShowXatu()
  TownHub.ValidateResources()
  RecruitmentMenu.ValidateResources()
  local choices = {
    { text('Recruitment_Menu_Draw'), true },
    { text('Recruitment_Menu_Draw_Five'),
      SV.EOTA.Meta.FacilityLevels.Xatu >= 3 },
    { text('Xatu_Menu_Explain'), true },
    { text('Recruitment_Menu_Odds'), true },
    { text('Xatu_Menu_TownGuide'), true },
    { STRINGS:FormatKey('EOTA_STORY_MEMORY_OPTION'), true },
    { text('Recruitment_Menu_Preview'), true },
    { STRINGS:FormatKey('MENU_CANCEL'), true }
  }
  Dialogue.Show('xatu', 'warm', 'Xatu_Recruitment_Welcome')
  UI:BeginChoiceMenu(text('Xatu_Menu_Title'), choices, 1, 8)
  UI:WaitForChoice()
  return TownHub.HandleXatuChoice(UI:ChoiceResult())
end

function TownHub.ShopCallbacks()
  return {
    Text = function(key, ...) return text('Shop_' .. key, ...) end,
    SetEmotion = function(alias) Dialogue.SetSpeaker('kecleon', alias) end,
    Explain = function()
      Dialogue.Show('kecleon', 'sales_pitch', 'Shop_Explain_Stock')
      Dialogue.Show('kecleon', 'pleased', 'Shop_Explain_Refresh')
      Dialogue.Show('kecleon', 'welcome', 'Shop_Explain_Reset')
    end
  }
end

function TownHub.ShowKecleon()
  TownHub.ValidateResources()
  Dialogue.Show('kecleon', 'welcome', 'Kecleon_Welcome')
  return Shop.Open(TownHub.ShopCallbacks())
end

local function facility_display_name(id)
  local key = 'Facility_Name_' .. id
  if type(STRINGS.MapStrings[key]) == 'string' and
      STRINGS.MapStrings[key] ~= '' then
    return text(key)
  end
  return id
end

local function show_facility_upgrades()
  local meta = SV.EOTA.Meta
  local id = FacilityUpgradeMenu.Select(meta)
  if id == nil then return false, 'cancelled' end
  local ready, reason, upgrade = Facilities.CanUpgrade(id, meta)
  if not ready then
    if reason == 'maximum_level' then
      UI:WaitShowDialogue(text('Facility_Upgrade_Max'))
    elseif reason == 'development_required' then
      UI:WaitShowDialogue(text('Construction_Development_Required',
        tostring(upgrade.RequiredDevelopment)))
    else
      UI:WaitShowDialogue(text('Town_Tokens_Required', '1'))
    end
    return false, reason
  end
  UI:ChoiceMenuYesNo(text('Facility_Upgrade_Confirm', facility_display_name(id),
    tostring(upgrade.ToLevel), text('Construction_One_Token')), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  local queued, job = Town.QueueConstruction(id)
  assert(queued == true, 'facility construction did not commit')
  Dialogue.SetSpeaker('timburr', 'proud')
  UI:WaitShowDialogue(text('Construction_Queued', facility_display_name(id),
    tostring(job.ToLevel), tostring(job.Sequence)))
  return true, job
end

local function buy_token()
  local price = Town.GetExpansionTokenPrice(SV.EOTA.Meta)
  UI:ChoiceMenuYesNo(text('Town_Token_Buy_Confirm',
    STRINGS:FormatKey('MONEY_AMOUNT', price)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  local bought, reason = Town.BuyExpansionToken()
  if not bought then
    UI:WaitShowDialogue(text('Town_Money_Required',
      STRINGS:FormatKey('MONEY_AMOUNT', price)))
    return false, reason
  end
  Dialogue.SetSpeaker('timburr', 'proud')
  UI:WaitShowDialogue(text('Town_Token_Bought',
    tostring(SV.EOTA.Meta.ExpansionTokens)))
  return true
end

function TownHub.ShowTimburr()
  TownHub.ValidateResources()
  local ok, err = State.Ensure()
  assert(ok, err)
  local meta = SV.EOTA.Meta
  Dialogue.SetSpeaker('timburr', 'neutral')
  UI:WaitShowDialogue(text('Timburr_Status', tostring(meta.TownDevelopmentPoints),
    tostring(meta.ExpansionTokens), tostring(meta.TotalVictories)))
  local choices = {
    { text('Timburr_Facilities_Option'), true },
    { text('Timburr_Buy_Token_Option',
      STRINGS:FormatKey('MONEY_AMOUNT', Town.GetExpansionTokenPrice(meta))), true },
    { STRINGS:FormatKey('MENU_CANCEL'), true }
  }
  UI:BeginChoiceMenu(text('Timburr_Menu_Title'), choices, 1, 3)
  UI:WaitForChoice()
  local choice = UI:ChoiceResult()
  if choice == 1 then return show_facility_upgrades() end
  if choice == 2 then return buy_token() end
  return false, 'cancelled'
end

function TownHub.PresentConstructionReveal(synchronous_load)
  local ok, err = State.Ensure()
  assert(ok, err)
  local reveal = SV.EOTA.Meta.Construction.PendingReveal
  if reveal == nil then return false end
  Recovery.BackupMainSave('acknowledge_construction_' .. tostring(reveal.Sequence))
  if synchronous_load ~= true then
    local timburr = CH('Timburr')
    if timburr ~= nil then GROUND:CharSetEmote(timburr, 'sweating', 2) end
    SOUND:PlaySE('Battle/Hit')
    GAME:WaitFrames(20)
  end
  local smoke_token = _DIAG.DevMode == true and
    System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN') or nil
  local automated = smoke_token ~= nil and smoke_token ~= ''
  if automated then
    PrintInfo('[EOTA] construction_reveal_presented sequence=' ..
      tostring(reveal.Sequence) .. ' facility=' .. reveal.FacilityId ..
      ' level=' .. tostring(reveal.ToLevel) ..
      ' visible=false automated=true')
  else
    SOUND:PlayFanfare('Fanfare/NewArea')
    Dialogue.SetSpeaker('timburr', 'proud')
    UI:WaitShowDialogue(text('Construction_Complete',
      facility_display_name(reveal.FacilityId),
      tostring(reveal.ToLevel)))
  end
  local acknowledged, job = Construction.AcknowledgeReveal(
    SV.EOTA.Meta, reveal.Sequence)
  assert(acknowledged == true and job.Sequence == reveal.Sequence,
    'construction reveal acknowledgement failed')
  GAME:GroundSave()
  PrintInfo('[EOTA] construction_reveal_completed sequence=' ..
    tostring(job.Sequence) .. ' facility=' .. job.FacilityId ..
    ' level=' .. tostring(job.ToLevel))
  return true, job
end

function TownHub.ShowPlot(kind)
  TownHub.ValidateResources()
  assert(Facilities.RULES[kind] ~= nil, 'unknown Echohaven facility plot')
  local ok, err = State.Ensure()
  assert(ok, err)
  if Facilities.IsUnlocked(kind, SV.EOTA.Meta) then
    return Facilities.Open(kind)
  end
  Dialogue.SetSpeaker('timburr', 'concerned')
  UI:WaitShowDialogue(text('Plot_Not_Built'))
  return false, 'locked'
end

function TownHub.ShowSign()
  TownHub.ValidateResources()
  UI:ResetSpeaker()
  UI:WaitShowDialogue(text('Town_Sign_Text'))
end

return TownHub
