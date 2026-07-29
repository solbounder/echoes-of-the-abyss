local State = require 'echoes_of_the_abyss.state'
local Recruitment = require 'echoes_of_the_abyss.recruitment'
local Catalog = require 'echoes_of_the_abyss.recruitment_catalog'
local Dialogue = require 'echoes_of_the_abyss.dialogue'

local RecruitmentMenu = {}

RecruitmentMenu.RESOURCE_KEYS = {
  'Recruitment_Status', 'Recruitment_Pity_Ready',
  'Recruitment_Pity_Progress', 'Recruitment_Pity_Deferred',
  'Recruitment_Pity_Exhausted',
  'Recruitment_Affinity_Entry', 'Recruitment_Affinity_None',
  'Recruitment_Confirm', 'Recruitment_Insufficient',
  'Recruitment_Confirm_Batch', 'Recruitment_Menu_Draw',
  'Recruitment_Menu_Draw_Five', 'Recruitment_Menu_Odds',
  'Recruitment_Amber_Tear_Hint', 'Recruitment_Archive', 'Recruitment_Five_Summary',
  'Recruitment_Unavailable_Rare'
  , 'Recruitment_Pity_Paused_Epic', 'Recruitment_Pity_Paused_Mythic',
  'Recruitment_ReducedFlash_On', 'Recruitment_ReducedFlash_Off',
  'Recruitment_ReducedFlash_Enable', 'Recruitment_ReducedFlash_Disable',
  'Recruitment_ReducedFlash_Enabled', 'Recruitment_ReducedFlash_Disabled',
  'Recruitment_Guarantee_Rules', 'Recruitment_Recent_Title',
  'Recruitment_Recent_None', 'Recruitment_Recent_Entry',
  'Recruitment_Recent_New', 'Recruitment_Recent_Duplicate',
  'Recruitment_Rarity_Common', 'Recruitment_Rarity_Uncommon',
  'Recruitment_Rarity_Rare', 'Recruitment_Rarity_Epic',
  'Recruitment_Rarity_Mythic', 'Recruitment_Menu_Preview',
  'Recruitment_Preview_Title', 'Recruitment_Preview_Unavailable'
}

local RARITY_ORDER = { 'common', 'uncommon', 'rare', 'epic', 'mythic' }
local RARITY_KEYS = {
  common = 'Recruitment_Rarity_Common',
  uncommon = 'Recruitment_Rarity_Uncommon',
  rare = 'Recruitment_Rarity_Rare',
  epic = 'Recruitment_Rarity_Epic',
  mythic = 'Recruitment_Rarity_Mythic'
}

local function text(key, ...)
  return STRINGS:Format(STRINGS.MapStrings[key], ...)
end

local function percent(basis_points)
  return string.format('%.2f%%', basis_points / 100)
end

function RecruitmentMenu.ValidateResources()
  for index = 1, #RecruitmentMenu.RESOURCE_KEYS do
    local key = RecruitmentMenu.RESOURCE_KEYS[index]
    assert(type(STRINGS.MapStrings[key]) == 'string' and
      #STRINGS.MapStrings[key] >= 4,
      'missing recruitment menu resource ' .. key)
  end
  return true
end

local function affinity_text(status)
  if #status.TopAffinities == 0 then
    return text('Recruitment_Affinity_None')
  end
  local values = {}
  for index = 1, #status.TopAffinities do
    local affinity = status.TopAffinities[index]
    local monster = _DATA:GetMonster(affinity.Species)
    assert(monster ~= nil, 'affinity species data is missing')
    values[#values + 1] = text(
      'Recruitment_Affinity_Entry',
      monster.Name:ToLocal(),
      tostring(affinity.Multiplier),
      tostring(affinity.Defeats))
  end
  return table.concat(values, ', ')
end

local function pity_text(status)
  if status.GuaranteeReady then return text('Recruitment_Pity_Ready') end
  if status.GuaranteeDeferred then return text('Recruitment_Pity_Deferred') end
  if status.Odds.LockedCount == 0 then return text('Recruitment_Pity_Exhausted') end
  return text('Recruitment_Pity_Progress',
    tostring(math.min(status.ConsecutiveDuplicates, 3)))
end

local function recent_history_text()
  local history = SV.EOTA.Meta.Recruitment.RecentResults
  local lines = { text('Recruitment_Recent_Title') }
  if #history == 0 then
    lines[#lines + 1] = text('Recruitment_Recent_None')
    return table.concat(lines, '[br]')
  end
  local first = math.max(1, #history - 4)
  for index = #history, first, -1 do
    local result = history[index]
    local monster = _DATA:GetMonster(result.Species)
    assert(monster ~= nil and RARITY_KEYS[result.Rarity] ~= nil,
      'recent recruitment result cannot be displayed')
    lines[#lines + 1] = text('Recruitment_Recent_Entry',
      tostring(result.PullNumber), monster.Name:ToLocal(),
      text(RARITY_KEYS[result.Rarity]),
      text(result.Duplicate and 'Recruitment_Recent_Duplicate' or
        'Recruitment_Recent_New'))
  end
  return table.concat(lines, '[br]')
end

function RecruitmentMenu.BuildStatus()
  RecruitmentMenu.ValidateResources()
  local ok, err = State.Ensure()
  assert(ok, err)
  local Team = require 'echoes_of_the_abyss.team'
  local status = Recruitment.GetStatus(
    SV.EOTA.Meta, Catalog, 3, nil, Team.GetRosterSpecies())
  local rarity = {}
  for index = 1, #RARITY_ORDER do
    local id = RARITY_ORDER[index]
    rarity[index] = percent(status.RarityBasisPoints[id] or 0)
  end
  status.Text = text(
    'Recruitment_Status',
    tostring(status.Price),
    tostring(_DATA.Save.ActiveTeam.Money),
    pity_text(status),
    tostring(#status.Odds.Entries),
    tostring(status.Odds.LockedCount),
    rarity[1], rarity[2], rarity[3], rarity[4], rarity[5],
    affinity_text(status))
  status.ArchiveText = text('Recruitment_Archive',
    tostring(SV.EOTA.Meta.Recruitment.TotalPulls), tostring(status.ConsecutiveDuplicates),
    tostring(SV.EOTA.Meta.Recruitment.SubEpicMisses or 0),
    tostring(SV.EOTA.Meta.Recruitment.NonMythicMisses or 0))
  if status.EpicPityPaused then status.ArchiveText = status.ArchiveText .. '[br]' .. text('Recruitment_Pity_Paused_Epic') end
  if status.MythicPityPaused then status.ArchiveText = status.ArchiveText .. '[br]' .. text('Recruitment_Pity_Paused_Mythic') end
  local flash_key = SV.EOTA.Meta.Recruitment.ReducedFlash and
    'Recruitment_ReducedFlash_On' or 'Recruitment_ReducedFlash_Off'
  status.ArchiveText = status.ArchiveText .. '[br]' ..
    text('Recruitment_Guarantee_Rules') .. '[br]' .. text(flash_key) ..
    '[br]' .. recent_history_text()
  return status
end

local function offer_reduced_flash_toggle()
  local enabled = SV.EOTA.Meta.Recruitment.ReducedFlash == true
  local prompt_key = enabled and
    'Recruitment_ReducedFlash_Disable' or 'Recruitment_ReducedFlash_Enable'
  UI:ChoiceMenuYesNo(text(prompt_key), false)
  UI:WaitForChoice()
  if UI:ChoiceResult() ~= true then return false end

  local Recovery = require 'echoes_of_the_abyss.recovery'
  Recovery.BackupMainSave('recruitment_reduced_flash')
  Recruitment.SetReducedFlash(SV.EOTA.Meta, not enabled)
  local valid, err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, err)
  GAME:GroundSave()
  Dialogue.SetSpeaker('xatu', 'neutral')
  UI:WaitShowDialogue(text(enabled and
    'Recruitment_ReducedFlash_Disabled' or 'Recruitment_ReducedFlash_Enabled'))
  return true
end

function RecruitmentMenu.ShowOdds()
  local status = RecruitmentMenu.BuildStatus()
  local intent = Recruitment.OpenPresentation('archive', 'Xatu', status.Text,
    status.ArchiveText, nil, SV.EOTA.Meta.Recruitment.ReducedFlash)
  if intent == nil then
    Dialogue.SetSpeaker('xatu', 'neutral')
    UI:WaitShowDialogue(status.Text)
    UI:WaitShowDialogue(status.ArchiveText)
    UI:WaitShowDialogue(text('Recruitment_Amber_Tear_Hint'))
  end
  offer_reduced_flash_toggle()
  PrintInfo('[EOTA] recruitment_odds_presented campaign_tier=' ..
    tostring(status.AvailabilityTier) ..
    ' available=' .. tostring(#status.Odds.Entries) ..
    ' locked=' .. tostring(status.Odds.LockedCount) ..
    ' price=' .. tostring(status.Price) ..
    ' pity=' .. tostring(status.ConsecutiveDuplicates))
  return status
end

function RecruitmentMenu.BuildPreviewCards()
  local rarities = { 'common', 'uncommon', 'rare', 'epic', 'mythic' }
  local species = { 'pikachu', 'eevee', 'lucario', 'absol', 'mew' }
  local cards = {}
  for index = 1, #species do
    local monster = _DATA:GetMonster(species[index])
    assert(monster ~= nil, 'Xatu preview species is missing')
    cards[index] = {
      Text = monster.Name:ToLocal() .. ' - ' ..
        text(RARITY_KEYS[rarities[index]]),
      Rarity = rarities[index]
    }
  end
  return cards
end

function RecruitmentMenu.ShowPreview()
  local status = RecruitmentMenu.BuildStatus()
  local intent = Recruitment.OpenPresentation(
    'reveal', text('Recruitment_Preview_Title'), status.Text,
    status.ArchiveText, RecruitmentMenu.BuildPreviewCards(),
    SV.EOTA.Meta.Recruitment.ReducedFlash)
  if intent == nil then
    Dialogue.SetSpeaker('xatu', 'concerned')
    UI:WaitShowDialogue(text('Recruitment_Preview_Unavailable'))
    return nil
  end
  PrintInfo('[EOTA] xatu_gacha_preview intent=' .. tostring(intent) ..
    ' cards=5 runtime_ui=true save_mutated=false')
  return intent
end

function RecruitmentMenu.Pull(count)
  count = count or 1
  local Team = require 'echoes_of_the_abyss.team'
  local status = RecruitmentMenu.BuildStatus()
  local price = Recruitment.GetBatchPrice(
    SV.EOTA.Meta.Recruitment.TotalPulls, count)
  if count == 5 and SV.EOTA.Meta.FacilityLevels.Xatu < 3 then
    return false, 'xatu_level_required'
  end
  if count == 5 and Recruitment.GetProductionOdds(Catalog, status.AvailabilityTier,
      SV.EOTA.Meta.DefeatAffinity, Team.GetRosterSpecies(), 'rare').TotalWeight == 0 then
    Dialogue.SetSpeaker('xatu', 'concerned')
    UI:WaitShowDialogue(text('Recruitment_Unavailable_Rare'))
    return false, 'rare_unavailable'
  end
  if _DATA.Save.ActiveTeam.Money < price then
    Dialogue.SetSpeaker('xatu', 'concerned')
    UI:WaitShowDialogue(text('Recruitment_Insufficient',
      tostring(price), tostring(_DATA.Save.ActiveTeam.Money)))
    return false, 'insufficient_funds'
  end
  Dialogue.SetSpeaker('xatu', 'omen')
  local confirm = count == 1 and
    text('Recruitment_Confirm', tostring(price)) or
    text('Recruitment_Confirm_Batch', tostring(count), tostring(price))
  UI:ChoiceMenuYesNo(confirm, false)
  UI:WaitForChoice()
  if UI:ChoiceResult() ~= true then return false, 'cancelled' end

  local committed, pending, committed_price = Recruitment.Pull(Catalog, count)
  if not committed and pending == 'rare_unavailable' then
    UI:WaitShowDialogue(text('Recruitment_Unavailable_Rare'))
    return false, pending
  end
  assert(committed == true and type(pending) == 'table' and
    committed_price == price and #pending.Results == count,
    'confirmed recruitment pull did not commit')

  -- Everything above this line is the transaction; everything below is only
  -- presentation. The batch is already committed and saved, so a staged
  -- reveal can be interrupted without costing the player anything.
  if RecruitmentMenu.USE_RITUAL and not automated_reveal() then
    Ritual.Begin(count)
    return true, pending
  end

  local revealed, used_batch_ui = Recruitment.ReconcilePendingReveal(false)
  assert(revealed ~= nil and
    revealed.PullNumber == pending.FirstPullNumber + count - 1,
    'recruitment reveal did not complete after the committed pull')
  if count == 5 and not used_batch_ui then
    local names = {}
    for _, result in ipairs(pending.Results) do
      names[#names + 1] = _DATA:GetMonster(result.Species).Name:ToLocal()
    end
    UI:WaitShowDialogue(text('Recruitment_Five_Summary', table.concat(names, ', ')))
  end
  return true, revealed
end

return RecruitmentMenu
