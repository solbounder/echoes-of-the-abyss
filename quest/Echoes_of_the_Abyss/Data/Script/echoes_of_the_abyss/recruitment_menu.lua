local State = require 'echoes_of_the_abyss.state'
local Recruitment = require 'echoes_of_the_abyss.recruitment'
local Catalog = require 'echoes_of_the_abyss.recruitment_catalog'
local Dialogue = require 'echoes_of_the_abyss.dialogue'

local RecruitmentMenu = {}

RecruitmentMenu.RESOURCE_KEYS = {
  'Recruitment_Status', 'Recruitment_Pity_Ready',
  'Recruitment_Pity_Progress', 'Recruitment_Pity_Exhausted',
  'Recruitment_Affinity_Entry', 'Recruitment_Affinity_None',
  'Recruitment_Confirm', 'Recruitment_Insufficient',
  'Recruitment_Confirm_Batch', 'Recruitment_Menu_Draw',
  'Recruitment_Menu_Draw_Five', 'Recruitment_Menu_Odds',
  'Recruitment_Amber_Tear_Hint'
}

local RARITY_ORDER = { 'common', 'uncommon', 'rare', 'epic', 'mythic' }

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
  if status.Odds.LockedCount == 0 then return text('Recruitment_Pity_Exhausted') end
  return text('Recruitment_Pity_Progress',
    tostring(math.min(status.ConsecutiveDuplicates, 3)))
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
  return status
end

function RecruitmentMenu.ShowOdds()
  local status = RecruitmentMenu.BuildStatus()
  Dialogue.SetSpeaker('xatu', 'neutral')
  UI:WaitShowDialogue(status.Text)
  UI:WaitShowDialogue(text('Recruitment_Amber_Tear_Hint'))
  PrintInfo('[EOTA] recruitment_odds_presented campaign_tier=' ..
    tostring(status.AvailabilityTier) ..
    ' available=' .. tostring(#status.Odds.Entries) ..
    ' locked=' .. tostring(status.Odds.LockedCount) ..
    ' price=' .. tostring(status.Price) ..
    ' pity=' .. tostring(status.ConsecutiveDuplicates))
  return status
end

function RecruitmentMenu.Pull(count)
  count = count or 1
  local status = RecruitmentMenu.BuildStatus()
  local price = Recruitment.GetBatchPrice(
    SV.EOTA.Meta.Recruitment.TotalPulls, count)
  if count == 5 and SV.EOTA.Meta.FacilityLevels.Xatu < 3 then
    return false, 'xatu_level_required'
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
  assert(committed == true and type(pending) == 'table' and
    committed_price == price and #pending.Results == count,
    'confirmed recruitment pull did not commit')
  local revealed = Recruitment.ReconcilePendingReveal(false)
  assert(revealed ~= nil and
    revealed.PullNumber == pending.FirstPullNumber + count - 1,
    'recruitment reveal did not complete after the committed pull')
  return true, revealed
end

return RecruitmentMenu
