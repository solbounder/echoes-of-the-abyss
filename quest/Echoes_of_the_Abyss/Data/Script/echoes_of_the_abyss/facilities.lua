require 'origin.common'
require 'origin.common_gen'
require 'origin.menu.skill.SkillSelectMenu'
require 'origin.menu.team.AssemblySelectMenu'
require 'origin.menu.InventorySelectMenu'

local State = require 'echoes_of_the_abyss.state'
local Recovery = require 'echoes_of_the_abyss.recovery'
local Dialogue = require 'echoes_of_the_abyss.dialogue'
local Campaign = require 'echoes_of_the_abyss.campaign'
local Town = require 'echoes_of_the_abyss.town'
local Salvage = require 'echoes_of_the_abyss.salvage'
local FacilityContracts = require 'echoes_of_the_abyss.facility_contracts'
local Team = require 'echoes_of_the_abyss.team'
local SecretRoutes = require 'echoes_of_the_abyss.secret_routes'

local Facilities = {}

Facilities.RULES = {
  Storage = { FacilityId = 'Storage', Service = 'Storage_Service', Character = 'Kangaskhan' },
  Bank = { FacilityId = 'Bank', Service = 'Bank_Service', Character = 'Duskull' },
  Training = { FacilityId = 'Electivire', Service = 'Training_Service', Character = 'Electivire' },
  Audino = { FacilityId = 'Audino', Service = 'Audino_Service', Character = 'Audino' },
  Cafe = { FacilityId = 'Spinda', Service = 'Cafe_Service', Character = 'Spinda' },
  Archive = { FacilityId = 'Noctowl', Service = 'Noctowl_Service', Character = 'Noctowl' },
  Appraisal = { FacilityId = 'Klefki', Service = 'Klefki_Service', Character = 'Klefki' },
  Evolution = { FacilityId = 'Kirlia', Service = 'Kirlia_Service', Character = 'Kirlia' },
  Swap = { FacilityId = 'Croagunk', Service = 'Croagunk_Service', Character = 'Croagunk' },
  Garden = { FacilityId = 'Combee', Service = 'Combee_Service', Character = 'Combee' },
  Ability = { FacilityId = 'Porygon2', Service = 'Porygon2_Service', Character = 'Porygon2' },
  Dojo = { FacilityId = 'Makuhita', Service = 'Makuhita_Service', Character = 'Makuhita' }
}

local VISUAL_KINDS = {
  'Storage', 'Bank', 'Training', 'Audino', 'Cafe',
  'Archive', 'Appraisal', 'Evolution', 'Swap', 'Garden', 'Ability', 'Dojo'
}

Facilities.STORAGE_CAPACITY = { [0] = 0, [1] = 64, [2] = 128, [3] = 256, [4] = -1 }

Facilities.RESOURCE_KEYS = {
  'Facility_Bank_Welcome', 'Facility_Storage_Welcome',
  'Facility_Training_Welcome', 'Training_Choose_Member',
  'Training_Choose_Move', 'Training_Replace', 'Training_Learned',
  'Training_Forgotten', 'Training_No_Eligible',
  'Facility_Audino_Welcome', 'Audino_Next_Level', 'Audino_Max_Level',
  'Facility_Cafe_Welcome', 'Cafe_No_Food',
  'Cafe_Choose_Food', 'Cafe_Choose_Member', 'Cafe_Complete',
  'Speaker_Bidoof', 'Bidoof_Welcome', 'Bidoof_Menu_Title',
  'Bidoof_Menu_Upgrade', 'Bidoof_Menu_Explain',
  'Bidoof_Menu_Protect', 'Bidoof_Protect_Title', 'Bidoof_Protect_Confirm',
  'Bidoof_Protect_Added', 'Bidoof_Protect_Removed', 'Bidoof_Protect_Full',
  'Bidoof_Capacity_Slots', 'Bidoof_Capacity_Unlimited',
  'Bidoof_Explain_Outcome', 'Bidoof_Explain_Selection',
  'Bidoof_Upgrade_Confirm', 'Bidoof_Upgrade_Queued',
  'Bidoof_Upgrade_Max', 'Bidoof_Upgrade_Token_Required',
  'Speaker_Noctowl', 'Archive_Welcome', 'Archive_Menu_Title',
  'Archive_Route_Entry', 'Archive_Status_Open', 'Archive_Status_Complete',
  'Archive_Detail_Open', 'Archive_Detail_Complete',
  'Archive_Secret_Entry', 'Archive_Secret_Confirm',
  'Archive_Secret_No_Money', 'Archive_Secret_Unlocked',
  'Archive_Secret_Status', 'Archive_Secret_Detail_Open',
  'Archive_Secret_Detail_Complete',
  'Speaker_Klefki', 'Appraisal_Welcome', 'Appraisal_Choose',
  'Appraisal_Empty', 'Appraisal_Confirm', 'Appraisal_No_Money',
  'Appraisal_Complete', 'Speaker_Kirlia', 'Evolution_Welcome',
  'Evolution_Choose', 'Evolution_Unavailable', 'Evolution_Not_Ready',
  'Evolution_Branch_Title', 'Evolution_Confirm', 'Evolution_Complete',
  'Speaker_Croagunk', 'Croagunk_Welcome', 'Croagunk_None',
  'Croagunk_Choose', 'Croagunk_Choose_Tribute', 'Croagunk_Confirm',
  'Croagunk_No_Money', 'Croagunk_Complete',
  'Speaker_Combee', 'Combee_Welcome', 'Combee_Empty', 'Combee_Confirm',
  'Combee_Complete', 'Speaker_Porygon2', 'Porygon2_Welcome',
  'Porygon2_Choose', 'Porygon2_No_Alternative', 'Porygon2_Ability_Title',
  'Porygon2_Confirm', 'Porygon2_No_Money', 'Porygon2_Complete',
  'Speaker_Makuhita', 'Makuhita_Welcome', 'Makuhita_No_Eligible',
  'Makuhita_Choose', 'Makuhita_Confirm', 'Makuhita_No_Money',
  'Makuhita_Complete'
}

local CAFE_FOODS = {
  food_apple = 200,
  food_apple_big = 400,
  food_banana = 800,
  berry_sitrus = 300
}

local function text(key, ...)
  return STRINGS:Format(STRINGS.MapStrings[key], ...)
end

local function set_enabled(name, enabled)
  if enabled then GROUND:Unhide(name) else GROUND:Hide(name) end
end

local function rule_for(kind)
  local rule = Facilities.RULES[kind]
  assert(rule ~= nil, 'unknown Echohaven facility ' .. tostring(kind))
  return rule
end

function Facilities.ValidateResources()
  for index = 1, #Facilities.RESOURCE_KEYS do
    local key = Facilities.RESOURCE_KEYS[index]
    assert(type(STRINGS.MapStrings[key]) == 'string' and
      #STRINGS.MapStrings[key] >= 3,
      'missing Echohaven facility resource ' .. key)
  end
  return true
end

function Facilities.IsUnlocked(kind, meta)
  local selected = meta or SV.EOTA.Meta
  local rule = rule_for(kind)
  return selected.FacilityLevels[rule.FacilityId] > 0
end

function Facilities.ApplyVisualState(meta)
  local selected = meta or SV.EOTA.Meta
  local result = {}
  for _, kind in ipairs(VISUAL_KINDS) do
    local rule = rule_for(kind)
    local unlocked = Facilities.IsUnlocked(kind, selected)
    set_enabled(rule.Service, true)
    set_enabled(rule.Character, unlocked)
    result[kind] = unlocked
  end
  -- Bidiza operates the recovery camp from the beginning.  Its internal
  -- facility ID is Bibarel solely to preserve existing schema-v5 saves.
  set_enabled('Bidoof_Service', true)
  set_enabled('Bidoof', true)
  result.Bidoof = true
  EOTA.FacilityVisualState = result
  PrintInfo('[EOTA] facility_visuals development=' ..
    tostring(selected.TownDevelopmentPoints) ..
    ' storage=' .. tostring(result.Storage) .. ' bank=' .. tostring(result.Bank) ..
    ' training=' .. tostring(result.Training) .. ' audino=' ..
    tostring(result.Audino) .. ' cafe=' .. tostring(result.Cafe))
  return result
end

function Facilities.VerifyVisualState(map, meta)
  local selected = meta or SV.EOTA.Meta
  local expected = {}
  for _, kind in ipairs(VISUAL_KINDS) do
    local rule = rule_for(kind)
    local unlocked = Facilities.IsUnlocked(kind, selected)
    local service = map:FindObject(rule.Service)
    local character = map:GetMapChar(rule.Character)
    assert(service ~= nil and character ~= nil and service.EntEnabled == true and
      character.EntEnabled == unlocked,
      'facility visual state changed for ' .. kind)
    expected[kind] = unlocked
  end
  assert(map:FindObject('Bidoof_Service') ~= nil and
    map:FindObject('Bidoof_Service').EntEnabled == true and
    map:GetMapChar('Bidoof') ~= nil and
    map:GetMapChar('Bidoof').EntEnabled == true,
    'Bidoof recovery camp visual state changed')
  expected.Bidoof = true
  return expected
end

local function recovery_capacity_text(level)
  local capacity = Salvage.GetCapacity(level)
  if capacity < 0 then return text('Bidoof_Capacity_Unlimited') end
  return text('Bidoof_Capacity_Slots', tostring(capacity))
end

function Facilities.ShowBidoof()
  local ok, err = State.Ensure()
  assert(ok, err)
  Facilities.ValidateResources()
  local meta = SV.EOTA.Meta
  local level = meta.FacilityLevels.Bibarel
  Dialogue.SetSpeaker('bidoof', 'welcome')
  UI:WaitShowDialogue(text('Bidoof_Welcome', tostring(level),
    recovery_capacity_text(level)))
  local choices = {
    { text('Bidoof_Menu_Upgrade'), true },
    { text('Bidoof_Menu_Protect'), level >= Salvage.FAVORITES_LEVEL },
    { text('Bidoof_Menu_Explain'), true },
    { STRINGS:FormatKey('MENU_CANCEL'), true }
  }
  UI:BeginChoiceMenu(text('Bidoof_Menu_Title'), choices, 1, 4)
  UI:WaitForChoice()
  local choice = UI:ChoiceResult()
  if choice == 3 then
    Dialogue.SetSpeaker('bidoof', 'neutral')
    UI:WaitShowDialogue(text('Bidoof_Explain_Outcome'))
    Dialogue.SetSpeaker('bidoof', 'proud')
    UI:WaitShowDialogue(text('Bidoof_Explain_Selection'))
    return true, 'explained'
  end
  if choice == 2 then
    local slots = InventorySelectMenu.run(text('Bidoof_Protect_Title'),
      function(slot)
        local item = _DATA.Save.ActiveTeam:GetInv(slot.Slot)
        local data = item:GetData()
        return data == nil or data.CannotDrop ~= true
      end, text('Bidoof_Protect_Confirm'), false, 1)
    if #slots == 0 then return false, 'cancelled' end
    local item = _DATA.Save.ActiveTeam:GetInv(slots[1].Slot)
    local changed, reason = Salvage.ToggleFavorite(item, meta, level)
    Dialogue.SetSpeaker('bidoof', changed and 'proud' or 'concerned')
    if reason == 'added' then
      UI:WaitShowDialogue(text('Bidoof_Protect_Added', item:GetDisplayName()))
    elseif reason == 'removed' then
      UI:WaitShowDialogue(text('Bidoof_Protect_Removed', item:GetDisplayName()))
    else
      UI:WaitShowDialogue(text('Bidoof_Protect_Full', recovery_capacity_text(level)))
    end
    if changed then GAME:GroundSave() end
    return changed, reason
  end
  if choice ~= 1 then return false, 'cancelled' end

  local ready, reason, offer = Town.CanQueue('Bibarel', meta)
  if not ready then
    Dialogue.SetSpeaker('bidoof', reason == 'maximum_level' and
      'proud' or 'concerned')
    if reason == 'maximum_level' then
      UI:WaitShowDialogue(text('Bidoof_Upgrade_Max'))
    else
      UI:WaitShowDialogue(text('Bidoof_Upgrade_Token_Required'))
    end
    return false, reason
  end

  UI:ChoiceMenuYesNo(text('Bidoof_Upgrade_Confirm',
    recovery_capacity_text(offer.ToLevel)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  local queued, job = Town.QueueConstruction('Bibarel')
  assert(queued == true, 'Bidoof recovery construction did not commit')
  Dialogue.SetSpeaker('bidoof', 'eager')
  UI:WaitShowDialogue(text('Bidoof_Upgrade_Queued',
    recovery_capacity_text(job.ToLevel), tostring(job.Sequence)))
  return true, job
end

function Facilities.GetStorageCapacity(meta)
  local selected = meta or SV.EOTA.Meta
  local capacity = Facilities.STORAGE_CAPACITY[selected.FacilityLevels.Storage]
  assert(capacity ~= nil, 'invalid storage facility level')
  return capacity
end

function Facilities.CanUpgrade(id, meta)
  return Town.CanQueue(id, meta or SV.EOTA.Meta)
end

function Facilities.Upgrade(id)
  return Town.QueueConstruction(id)
end

function Facilities.ShowBank()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Bank', SV.EOTA.Meta), 'bank is locked')
  Dialogue.SetSpeaker('duskull', 'welcome')
  UI:WaitShowDialogue(text('Facility_Bank_Welcome'))
  Recovery.BackupMainSave('use_bank')
  UI:BankMenu()
  UI:WaitForChoice()
  GAME:GroundSave()
end

function Facilities.ShowStorage()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Storage', SV.EOTA.Meta), 'storage is locked')
  Dialogue.SetSpeaker('kangaskhan', 'welcome')
  UI:WaitShowDialogue(text('Facility_Storage_Welcome'))
  Recovery.BackupMainSave('use_storage')
  local capacity = Facilities.GetStorageCapacity(SV.EOTA.Meta)
  local open = true
  while open do
    local has_items = GAME:GetPlayerBagCount() + GAME:GetPlayerEquippedCount() > 0
    local has_storage = GAME:GetPlayerStorageCount() > 0
    local choices = {
      { STRINGS:FormatKey('MENU_STORAGE_STORE'), has_items },
      { STRINGS:FormatKey('MENU_STORAGE_TAKE_ITEM'), has_storage },
      { STRINGS:FormatKey('MENU_STORAGE_STORE_ALL'), has_items },
      { STRINGS:FormatKey('MENU_CANCEL'), true }
    }
    UI:BeginChoiceMenu(STRINGS:FormatKey('DLG_WHAT_DO'), choices, 1, 4)
    UI:WaitForChoice()
    local choice = UI:ChoiceResult()
    if choice == 1 then
      UI:StorageMenu(capacity)
      UI:WaitForChoice()
    elseif choice == 2 then
      UI:WithdrawMenu()
      UI:WaitForChoice()
    elseif choice == 3 then
      UI:ChoiceMenuYesNo(STRINGS:FormatKey('DLG_STORE_ALL_CONFIRM'), false)
      UI:WaitForChoice()
      if UI:ChoiceResult() then GAME:DepositAll(capacity) end
    else
      open = false
    end
  end
  GAME:GroundSave()
end

local function select_member(predicate)
  local member = AssemblySelectMenu.run(predicate, false)
  if member == nil then UI:WaitShowDialogue(text('Training_No_Eligible')) end
  return member
end

local function recall_move()
  UI:WaitShowDialogue(text('Training_Choose_Member'))
  local member = select_member(function(character) return GAME:CanRelearn(character) end)
  if member == nil then return false end
  UI:WaitShowDialogue(text('Training_Choose_Move', member:GetDisplayName(true)))
  local move = SkillSelectMenu.runRelearnMenu(member)
  if move == '' then return false end
  Recovery.BackupMainSave('training_relearn')
  if not COMMON.LearnMoveFlow(member, move, text('Training_Replace')) then return false end
  GAME:GroundSave()
  UI:WaitShowDialogue(text('Training_Learned', member:GetDisplayName(true),
    _DATA:GetSkill(move):GetIconName()))
  return true
end

local function forget_move()
  UI:WaitShowDialogue(text('Training_Choose_Member'))
  local member = select_member(function(character) return GAME:CanForget(character) end)
  if member == nil then return false end
  UI:ForgetMenu(member)
  UI:WaitForChoice()
  local slot = UI:ChoiceResult()
  if slot < 0 then return false end
  local move = GAME:GetCharacterSkill(member, slot)
  Recovery.BackupMainSave('training_forget')
  GAME:ForgetSkill(member, slot)
  GAME:GroundSave()
  UI:WaitShowDialogue(text('Training_Forgotten', member:GetDisplayName(true),
    _DATA:GetSkill(move):GetIconName()))
  return true
end

function Facilities.ShowTraining()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Training', SV.EOTA.Meta), 'training is locked')
  Dialogue.SetSpeaker('electivire', 'ready')
  UI:WaitShowDialogue(text('Facility_Training_Welcome'))
  local choices = {
    { STRINGS:FormatKey('MENU_RECALL_SKILL'), true },
    { STRINGS:FormatKey('MENU_FORGET_SKILL'), true },
    { STRINGS:FormatKey('MENU_CANCEL'), true }
  }
  UI:BeginChoiceMenu(STRINGS:FormatKey('DLG_WHAT_DO'), choices, 1, 3)
  UI:WaitForChoice()
  if UI:ChoiceResult() == 1 then return recall_move() end
  if UI:ChoiceResult() == 2 then return forget_move() end
  return false
end

function Facilities.ShowAudino()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Audino', SV.EOTA.Meta), 'Audino is locked')
  local level = SV.EOTA.Meta.FacilityLevels.Audino
  local percent = FacilityContracts.AUDINO_EXP_PERCENT[level]
  assert(percent ~= nil, 'Audino reserve EXP level is invalid')
  Dialogue.SetSpeaker('audino', 'warm')
  UI:WaitShowDialogue(text('Facility_Audino_Welcome', tostring(percent)))
  if level < 3 then
    UI:WaitShowDialogue(text('Audino_Next_Level',
      tostring(FacilityContracts.AUDINO_EXP_PERCENT[level + 1])))
  else
    UI:WaitShowDialogue(text('Audino_Max_Level'))
  end
  return true, percent
end

local function add_exp(member, amount)
  member.EXP = member.EXP + amount
  local growth = _DATA:GetMonster(member.BaseForm.Species).EXPTable
  local growth_data = _DATA:GetGrowth(growth)
  while member.Level < _DATA.Start.MaxLevel and
      member.EXP >= growth_data:GetExpToNext(member.Level) do
    member.EXP = member.EXP - growth_data:GetExpToNext(member.Level)
    member.Level = member.Level + 1
  end
  if member.Level >= _DATA.Start.MaxLevel then member.EXP = 0 end
  member:FullRestore()
end

function Facilities.ShowCafe()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Cafe', SV.EOTA.Meta), 'cafe is locked')
  Dialogue.SetSpeaker('spinda', 'cheerful')
  UI:WaitShowDialogue(text('Facility_Cafe_Welcome'))
  local foods = {}
  for slot = 0, GAME:GetPlayerBagCount() - 1 do
    local item = GAME:GetPlayerBagItem(slot)
    local exp = CAFE_FOODS[tostring(item.ID)]
    if exp ~= nil then
      foods[#foods + 1] = { Slot = slot, ItemId = tostring(item.ID), EXP = exp }
    end
  end
  if #foods == 0 then
    UI:WaitShowDialogue(text('Cafe_No_Food'))
    return false
  end
  local choices = {}
  for index = 1, #foods do
    choices[index] = { _DATA:GetItem(foods[index].ItemId):GetIconName(), true }
  end
  choices[#choices + 1] = { STRINGS:FormatKey('MENU_CANCEL'), true }
  UI:BeginChoiceMenu(text('Cafe_Choose_Food'), choices, 1, #choices)
  UI:WaitForChoice()
  local food = foods[UI:ChoiceResult()]
  if food == nil then return false end
  UI:WaitShowDialogue(text('Cafe_Choose_Member'))
  local member = AssemblySelectMenu.run(function(character)
    return character.Level < _DATA.Start.MaxLevel
  end, false)
  if member == nil then return false end
  Recovery.BackupMainSave('spinda_juice')
  GAME:TakePlayerBagItem(food.Slot, true)
  add_exp(member, food.EXP)
  GAME:GroundSave()
  UI:WaitShowDialogue(text('Cafe_Complete', member:GetDisplayName(true),
    tostring(food.EXP)))
  return true
end

function Facilities.ShowArchive()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Archive', SV.EOTA.Meta), 'archive is locked')
  Dialogue.SetSpeaker('noctowl', 'welcome')
  UI:WaitShowDialogue(text('Archive_Welcome'))
  local entries = {}
  for _, entry in ipairs(Campaign.UnlockedEntries()) do
    entries[#entries + 1] = { Entry = entry, Purchase = false }
  end
  for _, entry in ipairs(SecretRoutes.AvailableEntries()) do
    entries[#entries + 1] = {
      Entry = entry,
      Purchase = not Campaign.IsUnlocked(entry.Id)
    }
  end
  local choices = {}
  for index = 1, #entries do
    local record = entries[index]
    local entry = record.Entry
    local completed = Campaign.IsCompleted(entry.Id)
    if record.Purchase then
      choices[index] = { text('Archive_Secret_Entry', Campaign.ZoneName(entry.Id),
        STRINGS:FormatKey('MONEY_AMOUNT', entry.Price)), true }
    else
      local status_key = entry.RouteKind == 'secret' and
        'Archive_Secret_Status' or (completed and
          'Archive_Status_Complete' or 'Archive_Status_Open')
      choices[index] = { text('Archive_Route_Entry', Campaign.ZoneName(entry.Id),
        tostring(entry.Level), text(status_key)), true }
    end
  end
  choices[#choices + 1] = { STRINGS:FormatKey('MENU_CANCEL'), true }
  UI:BeginChoiceMenu(text('Archive_Menu_Title'), choices, 1, #choices)
  UI:WaitForChoice()
  local record = entries[UI:ChoiceResult()]
  if record == nil then return false, 'cancelled' end
  local entry = record.Entry
  if record.Purchase then
    Dialogue.SetSpeaker('noctowl', 'focused')
    UI:ChoiceMenuYesNo(text('Archive_Secret_Confirm', Campaign.ZoneName(entry.Id),
      STRINGS:FormatKey('MONEY_AMOUNT', entry.Price),
      STRINGS:FormatKey('MONEY_AMOUNT', GAME:GetPlayerMoney())), false)
    UI:WaitForChoice()
    if not UI:ChoiceResult() then return false, 'cancelled' end
    local purchased, reason = SecretRoutes.Buy(entry.Id)
    if not purchased then
      Dialogue.SetSpeaker('noctowl', 'concerned')
      UI:WaitShowDialogue(text('Archive_Secret_No_Money'))
      return false, reason
    end
    Dialogue.SetSpeaker('noctowl', 'pleased')
    UI:WaitShowDialogue(text('Archive_Secret_Unlocked', Campaign.ZoneName(entry.Id)))
    return true, entry.Id
  end
  local completed = Campaign.IsCompleted(entry.Id)
  Dialogue.SetSpeaker('noctowl', completed and 'pleased' or 'focused')
  local detail_key
  if entry.RouteKind == 'secret' then
    detail_key = completed and 'Archive_Secret_Detail_Complete' or
      'Archive_Secret_Detail_Open'
  else
    detail_key = completed and 'Archive_Detail_Complete' or
      'Archive_Detail_Open'
  end
  UI:WaitShowDialogue(text(detail_key,
    Campaign.ZoneName(entry.Id), tostring(entry.Level)))
  return true, entry.Id
end

function Facilities.ShowAppraisal()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Appraisal', SV.EOTA.Meta), 'appraisal is locked')
  local price = 150
  Dialogue.SetSpeaker('klefki', 'welcome')
  UI:WaitShowDialogue(text('Appraisal_Welcome',
    STRINGS:FormatKey('MONEY_AMOUNT', price)))
  if GAME:GetPlayerBagCount() + GAME:GetPlayerEquippedCount() < 1 then
    Dialogue.SetSpeaker('klefki', 'concerned')
    UI:WaitShowDialogue(text('Appraisal_Empty'))
    return false, 'empty'
  end
  UI:WaitShowDialogue(text('Appraisal_Choose'))
  UI:AppraiseMenu()
  UI:WaitForChoice()
  local cart = UI:ChoiceResult()
  if cart == nil or #cart == 0 then return false, 'cancelled' end
  local total = #cart * price
  if total > GAME:GetPlayerMoney() then
    Dialogue.SetSpeaker('klefki', 'concerned')
    UI:WaitShowDialogue(text('Appraisal_No_Money',
      STRINGS:FormatKey('MONEY_AMOUNT', total)))
    return false, 'insufficient_funds', total
  end
  UI:ChoiceMenuYesNo(text('Appraisal_Confirm', tostring(#cart),
    STRINGS:FormatKey('MONEY_AMOUNT', total)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end

  Recovery.BackupMainSave('klefki_appraisal')
  local treasure = {}
  for index = #cart, 1, -1 do
    local box
    if cart[index].IsEquipped then
      box = GAME:GetPlayerEquippedItem(cart[index].Slot)
      GAME:TakePlayerEquippedItem(cart[index].Slot, true)
    else
      box = GAME:GetPlayerBagItem(cart[index].Slot)
      GAME:TakePlayerBagItem(cart[index].Slot, true)
    end
    local item_data = _DATA:GetItem(box.HiddenValue)
    treasure[#treasure + 1] = {
      Box = box,
      Item = RogueEssence.Dungeon.InvItem(
        box.HiddenValue, false, item_data.MaxStack)
    }
  end
  GAME:RemoveFromPlayerMoney(total)
  SOUND:PlayBattleSE('DUN_Explosion')
  SOUND:PlayFanfare('Fanfare/Treasure')
  Dialogue.SetSpeaker('klefki', 'pleased')
  UI:WaitShowDialogue(text('Appraisal_Complete'))
  UI:SpoilsMenu(treasure)
  UI:WaitForChoice()
  for index = 1, #treasure do
    local item = treasure[index].Item
    GAME:GivePlayerItem(item.ID, item.Amount, false, item.HiddenValue)
  end
  GAME:GroundSave()
  return true, #treasure
end

function Facilities.ShowEvolution()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Evolution', SV.EOTA.Meta), 'evolution is locked')
  Dialogue.SetSpeaker('kirlia', 'welcome')
  UI:WaitShowDialogue(text('Evolution_Welcome'))
  UI:WaitShowDialogue(text('Evolution_Choose'))
  local member = AssemblySelectMenu.run()
  if member == nil then return false, 'cancelled' end
  if not GAME:CanPromote(member) then
    Dialogue.SetSpeaker('kirlia', 'concerned')
    UI:WaitShowDialogue(text('Evolution_Unavailable', member:GetDisplayName(true)))
    return false, 'no_evolution'
  end
  local branches = GAME:GetAvailablePromotions(member, '')
  if #branches == 0 then
    Dialogue.SetSpeaker('kirlia', 'concerned')
    UI:WaitShowDialogue(text('Evolution_Not_Ready', member:GetDisplayName(true)))
    return false, 'requirements'
  end
  local branch = branches[1]
  if #branches > 1 then
    local choices = {}
    for index = 1, #branches do
      choices[index] = { _DATA:GetMonster(branches[index].Result):GetColoredName(), true }
    end
    choices[#choices + 1] = { STRINGS:FormatKey('MENU_CANCEL'), true }
    UI:BeginChoiceMenu(text('Evolution_Branch_Title',
      member:GetDisplayName(true)), choices, 1, #choices)
    UI:WaitForChoice()
    branch = branches[UI:ChoiceResult()]
    if branch == nil then return false, 'cancelled' end
  end
  local result = _DATA:GetMonster(branch.Result)
  UI:ChoiceMenuYesNo(text('Evolution_Confirm', member:GetDisplayName(true),
    result:GetColoredName()), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end

  Recovery.BackupMainSave('kirlia_evolution')
  local previous_name = member:GetDisplayName(true)
  SOUND:PlayBattleSE('EVT_Evolution_Start')
  GAME:FadeOut(true, 20)
  GAME:PromoteCharacter(member, branch, '')
  COMMON.RespawnAllies()
  GAME:WaitFrames(20)
  GAME:FadeIn(20)
  SOUND:PlayFanfare('Fanfare/Promotion')
  GAME:CheckLevelSkills(member, 0)
  if member.Level > 1 then GAME:CheckLevelSkills(member, member.Level - 1) end
  GAME:GroundSave()
  Dialogue.SetSpeaker('kirlia', 'pleased')
  UI:WaitShowDialogue(text('Evolution_Complete', previous_name,
    result:GetColoredName()))
  return true, tostring(branch.Result)
end

local function item_name(item_id)
  return RogueEssence.Dungeon.InvItem(item_id):GetDisplayName()
end

local function remove_trade_items(items)
  for index = #items, 1, -1 do
    local slot = GAME:FindPlayerItem(items[index], true, true)
    if not slot:IsValid() then
      GAME:TakePlayerStorageItem(items[index])
    elseif slot.IsEquipped then
      GAME:TakePlayerEquippedItem(slot.Slot)
    else
      GAME:TakePlayerBagItem(slot.Slot)
    end
  end
end

function Facilities.ShowCroagunk()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Swap', SV.EOTA.Meta), 'Croagunk is locked')
  Dialogue.SetSpeaker('croagunk', 'welcome')
  UI:WaitShowDialogue(text('Croagunk_Welcome',
    tostring(SV.EOTA.Meta.FacilityLevels.Croagunk)))
  local catalog = FacilityContracts.BuildSwapCatalog(
    SV.EOTA.Meta.FacilityLevels.Croagunk, COMMON_GEN.TRADES,
    function(item) return _DATA:GetItem(item).Rarity end)
  if not UI:CanSwapMenu(catalog) then
    Dialogue.SetSpeaker('croagunk', 'concerned')
    UI:WaitShowDialogue(text('Croagunk_None'))
    return false, 'no_trade'
  end
  UI:WaitShowDialogue(text('Croagunk_Choose'))
  UI:SwapMenu(catalog, FacilityContracts.SWAP_PRICES)
  UI:WaitForChoice()
  local trade = catalog[UI:ChoiceResult()]
  if trade == nil then return false, 'cancelled' end

  local tribute = {}
  local free_slots = 0
  for index = 1, #trade.ReqItem do
    if trade.ReqItem[index] == '' then
      free_slots = free_slots + 1
    else
      tribute[#tribute + 1] = trade.ReqItem[index]
    end
  end
  if free_slots > 0 then
    UI:WaitShowDialogue(text('Croagunk_Choose_Tribute', item_name(trade.Item)))
    UI:TributeMenu(free_slots)
    UI:WaitForChoice()
    local chosen = UI:ChoiceResult()
    if chosen == nil or #chosen ~= free_slots then return false, 'cancelled' end
    for index = 1, #chosen do tribute[#tribute + 1] = chosen[index] end
  end

  local names = {}
  for index = 1, #tribute do names[index] = item_name(tribute[index]) end
  local rarity = _DATA:GetItem(trade.Item).Rarity
  local price = FacilityContracts.SWAP_PRICES[rarity] or 0
  UI:ChoiceMenuYesNo(text('Croagunk_Confirm', STRINGS:CreateList(names),
    item_name(trade.Item), STRINGS:FormatKey('MONEY_AMOUNT', price)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  if GAME:GetPlayerMoney() < price then
    Dialogue.SetSpeaker('croagunk', 'concerned')
    UI:WaitShowDialogue(text('Croagunk_No_Money',
      STRINGS:FormatKey('MONEY_AMOUNT', price)))
    return false, 'insufficient_funds', price
  end

  Recovery.BackupMainSave('croagunk_swap')
  remove_trade_items(tribute)
  if price > 0 then GAME:RemoveFromPlayerMoney(price) end
  GAME:GivePlayerStorageItem(trade.Item, 1, false, '')
  GAME:GroundSave()
  SOUND:PlayFanfare('Fanfare/Treasure')
  Dialogue.SetSpeaker('croagunk', 'pleased')
  UI:WaitShowDialogue(text('Croagunk_Complete', item_name(trade.Item)))
  return true, trade.Item
end

function Facilities.ShowCombee()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Garden', SV.EOTA.Meta), 'Combee is locked')
  local meta = SV.EOTA.Meta
  local level = meta.FacilityLevels.Combee
  local ready = #meta.Garden.ReadyHarvests
  local threshold = FacilityContracts.GARDEN_THRESHOLDS[level]
  Dialogue.SetSpeaker('combee', 'welcome')
  UI:WaitShowDialogue(text('Combee_Welcome', tostring(ready), tostring(level),
    tostring(meta.Garden.FloorProgress), tostring(threshold)))
  if ready == 0 then
    Dialogue.SetSpeaker('combee', 'concerned')
    UI:WaitShowDialogue(text('Combee_Empty'))
    return false, 'empty'
  end
  UI:ChoiceMenuYesNo(text('Combee_Confirm', tostring(ready)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end

  Recovery.BackupMainSave('combee_harvest')
  local harvests = FacilityContracts.ClaimGarden(meta)
  for index = 1, #harvests do
    GAME:GivePlayerStorageItem(harvests[index], 1, false, '')
  end
  local valid, validation_err = State.ValidateMeta(meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  Dialogue.SetSpeaker('combee', 'pleased')
  UI:WaitShowDialogue(text('Combee_Complete', tostring(#harvests)))
  return true, harvests
end

function Facilities.ShowPorygon2()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Ability', SV.EOTA.Meta), 'Porygon2 is locked')
  Dialogue.SetSpeaker('porygon2', 'welcome')
  UI:WaitShowDialogue(text('Porygon2_Welcome',
    STRINGS:FormatKey('MONEY_AMOUNT', FacilityContracts.PORYGON2_PRICE)))
  UI:WaitShowDialogue(text('Porygon2_Choose'))
  local member = AssemblySelectMenu.run()
  if member == nil then return false, 'cancelled' end
  local form = _DATA:GetMonster(member.BaseForm.Species).Forms[member.BaseForm.Form]
  local current = tostring(member.BaseIntrinsics[0])
  local abilities = FacilityContracts.LegalIntrinsics(form, current, '')
  if #abilities == 0 then
    Dialogue.SetSpeaker('porygon2', 'concerned')
    UI:WaitShowDialogue(text('Porygon2_No_Alternative',
      member:GetDisplayName(true)))
    return false, 'no_alternative'
  end
  local choices = {}
  for index = 1, #abilities do
    choices[index] = { _DATA:GetIntrinsic(abilities[index]):GetColoredName(), true }
  end
  choices[#choices + 1] = { STRINGS:FormatKey('MENU_CANCEL'), true }
  UI:BeginChoiceMenu(text('Porygon2_Ability_Title',
    member:GetDisplayName(true)), choices, 1, #choices)
  UI:WaitForChoice()
  local selected = abilities[UI:ChoiceResult()]
  if selected == nil then return false, 'cancelled' end
  local price = FacilityContracts.PORYGON2_PRICE
  UI:ChoiceMenuYesNo(text('Porygon2_Confirm', member:GetDisplayName(true),
    _DATA:GetIntrinsic(selected):GetColoredName(),
    STRINGS:FormatKey('MONEY_AMOUNT', price)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  if GAME:GetPlayerMoney() < price then
    Dialogue.SetSpeaker('porygon2', 'concerned')
    UI:WaitShowDialogue(text('Porygon2_No_Money',
      STRINGS:FormatKey('MONEY_AMOUNT', price)))
    return false, 'insufficient_funds', price
  end

  Recovery.BackupMainSave('porygon2_ability')
  GAME:RemoveFromPlayerMoney(price)
  member:LearnIntrinsic(selected, 0)
  member:FullRestore()
  GAME:GroundSave()
  Dialogue.SetSpeaker('porygon2', 'pleased')
  UI:WaitShowDialogue(text('Porygon2_Complete', member:GetDisplayName(true),
    _DATA:GetIntrinsic(selected):GetColoredName()))
  return true, selected
end

local function strongest_roster_level()
  local strongest = 1
  for _, character in ipairs(Team.GetRosterCharacters()) do
    strongest = math.max(strongest, character.Level)
  end
  return strongest
end

function Facilities.ShowMakuhita()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(Facilities.IsUnlocked('Dojo', SV.EOTA.Meta), 'Makuhita is locked')
  local level = SV.EOTA.Meta.FacilityLevels.Makuhita
  local strongest = strongest_roster_level()
  Dialogue.SetSpeaker('makuhita', 'welcome')
  UI:WaitShowDialogue(text('Makuhita_Welcome', tostring(strongest),
    tostring(FacilityContracts.MAKUHITA_LEVEL_CAPS[level])))
  UI:WaitShowDialogue(text('Makuhita_Choose'))
  local member = AssemblySelectMenu.run(function(character)
    local target = FacilityContracts.MakuhitaTarget(character.Level, strongest,
      level, _DATA.Start.MaxLevel)
    return character.Level < target
  end, false)
  if member == nil then
    Dialogue.SetSpeaker('makuhita', 'concerned')
    UI:WaitShowDialogue(text('Makuhita_No_Eligible'))
    return false, 'no_eligible_member'
  end
  local target = FacilityContracts.MakuhitaTarget(member.Level, strongest,
    level, _DATA.Start.MaxLevel)
  local old_level = member.Level
  local price = FacilityContracts.MakuhitaPrice(old_level, target)
  UI:ChoiceMenuYesNo(text('Makuhita_Confirm', member:GetDisplayName(true),
    tostring(target), STRINGS:FormatKey('MONEY_AMOUNT', price)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  if GAME:GetPlayerMoney() < price then
    Dialogue.SetSpeaker('makuhita', 'concerned')
    UI:WaitShowDialogue(text('Makuhita_No_Money',
      STRINGS:FormatKey('MONEY_AMOUNT', price)))
    return false, 'insufficient_funds', price
  end

  local old_hp = member.MaxHP
  local old_speed = member.BaseSpeed
  local old_atk = member.BaseAtk
  local old_def = member.BaseDef
  local old_sp_atk = member.BaseMAtk
  local old_sp_def = member.BaseMDef
  Recovery.BackupMainSave('makuhita_level')
  GAME:RemoveFromPlayerMoney(price)
  member.Level = target
  member.EXP = 0
  member:FullRestore()
  UI:SetCustomMenu(RogueEssence.Menu.LevelUpMenu(member, old_level, old_hp,
    old_speed, old_atk, old_def, old_sp_atk, old_sp_def))
  UI:WaitForChoice()
  GAME:CheckLevelSkills(member, old_level)
  GAME:GroundSave()
  Dialogue.SetSpeaker('makuhita', 'pleased')
  UI:WaitShowDialogue(text('Makuhita_Complete', member:GetDisplayName(true),
    tostring(target)))
  return true, target
end

function Facilities.Open(kind)
  if kind == 'Bank' then return Facilities.ShowBank() end
  if kind == 'Storage' then return Facilities.ShowStorage() end
  if kind == 'Training' then return Facilities.ShowTraining() end
  if kind == 'Audino' then return Facilities.ShowAudino() end
  if kind == 'Cafe' then return Facilities.ShowCafe() end
  if kind == 'Bidoof' then return Facilities.ShowBidoof() end
  if kind == 'Archive' then return Facilities.ShowArchive() end
  if kind == 'Appraisal' then return Facilities.ShowAppraisal() end
  if kind == 'Evolution' then return Facilities.ShowEvolution() end
  if kind == 'Swap' then return Facilities.ShowCroagunk() end
  if kind == 'Garden' then return Facilities.ShowCombee() end
  if kind == 'Ability' then return Facilities.ShowPorygon2() end
  if kind == 'Dojo' then return Facilities.ShowMakuhita() end
  error('unknown Echohaven facility ' .. tostring(kind))
end

return Facilities
