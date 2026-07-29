local State = require 'echoes_of_the_abyss.state'
local Campaign = require 'echoes_of_the_abyss.campaign'
local Recovery = require 'echoes_of_the_abyss.recovery'
local Dialogue = require 'echoes_of_the_abyss.dialogue'

local Missions = {}

Missions.RANKS = {
  { Id = 'bronze', Points = 0, Slots = 4 },
  { Id = 'silver', Points = 100, Slots = 5 },
  { Id = 'gold', Points = 300, Slots = 6 },
  { Id = 'platinum', Points = 700, Slots = 7 },
  { Id = 'diamond', Points = 1400, Slots = 8 },
  { Id = 'master', Points = 2500, Slots = 8 }
}

Missions.SECRET_FLOORS = {
  eota_tiny_tunnel = 9,
  eota_wayward_wetlands = 17,
  eota_geode_crevice = 14,
  eota_sleeping_caldera = 19
}

Missions.TARGET_SPECIES = {
  'caterpie', 'weedle', 'pidgey', 'rattata', 'zubat', 'oddish', 'paras',
  'psyduck', 'cubone', 'eevee', 'sentret', 'zigzagoon'
}

Missions.NORMAL_ITEMS = {
  'berry_oran', 'berry_leppa', 'food_apple', 'seed_reviver', 'berry_sitrus',
  'gummi_rainbow'
}

Missions.EXTREME_ITEMS = {
  'seed_joy', 'loot_nugget', 'loot_star_piece', 'seed_reviver', 'gummi_dx'
}
Missions.EMPOWERMENT_SEED_REWARD_RATE_PERCENT = 1

Missions.RESOURCE_KEYS = {
  'Mission_Board_Welcome', 'Mission_Board_Title', 'Mission_Board_Empty',
  'Mission_Board_Offer', 'Mission_Board_Accepted', 'Mission_Board_Completed',
  'Mission_Board_Job',
  'Mission_Detail', 'Mission_Reward_Money', 'Mission_Reward_Item',
  'Mission_Reward_Both', 'Mission_Accept_Confirm', 'Mission_Accepted_Message',
  'Mission_Accept_Many_Confirm', 'Mission_Accepted_Many_Message',
  'Mission_Capacity_Full',
  'Mission_Abandon_Confirm', 'Mission_Abandoned_Message',
  'Mission_Active_Title', 'Mission_Active_Empty',
  'Mission_Active_Controls', 'Mission_Completed_Return',
  'Mission_Claimed_Bag', 'Mission_Claimed_Storage', 'Mission_Claimed_Sold',
  'Mission_Reward_Thanks', 'Mission_Reward_Delivery_Bag',
  'Mission_Reward_Delivery_Storage', 'Mission_Reward_Delivery_Sold',
  'Mission_Reward_Points', 'Mission_Reward_Compact_Header',
  'Mission_Reward_Compact_Line', 'Mission_Reward_Compact_Total',
  'Mission_Rank_Up', 'Mission_Class_Normal', 'Mission_Class_Extreme',
  'Mission_Menu_Title', 'Mission_Menu_List_Entry', 'Mission_Menu_Header',
  'Mission_Menu_Target', 'Mission_Menu_Dungeon', 'Mission_Menu_Floor',
  'Mission_Menu_Class', 'Mission_Menu_Reward',
  'Mission_Menu_Rescue_Points', 'Mission_Menu_Status',
  'Mission_Menu_Status_Offered', 'Mission_Menu_Status_Accepted',
  'Mission_Menu_Status_Completed', 'Mission_Menu_Shoulder_Keys',
  'Mission_Menu_Controls', 'Mission_Menu_Page_Hint',
  'Mission_Rank_bronze', 'Mission_Rank_silver', 'Mission_Rank_gold',
  'Mission_Rank_platinum', 'Mission_Rank_diamond', 'Mission_Rank_master'
}

local function text(key, ...)
  return STRINGS:Format(STRINGS.MapStrings[key], ...)
end

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

local function next_random(random, maximum)
  assert(type(random) == 'table' and is_integer(random.Value) and
    is_integer(maximum) and maximum >= 1, 'invalid mission random request')
  random.Value = (random.Value * 48271) % 2147483647
  return (random.Value % maximum) + 1
end

local function board_seed(meta, revision)
  local seed = (meta.LastSettledAttemptSequence * 104729 +
    meta.TotalVictories * 13007 + meta.Missions.RescuePoints * 433 +
    meta.Missions.NextJobId * 97 + revision * 65537) % 2147483647
  if seed == 0 then seed = 1 end
  return seed
end

local function rank_index(points)
  local selected = 1
  for index = 2, #Missions.RANKS do
    if points < Missions.RANKS[index].Points then break end
    selected = index
  end
  return selected
end

function Missions.Rank(points)
  local index = rank_index(points)
  return Missions.RANKS[index], index
end

function Missions.RankStatus(meta)
  local selected = meta or SV.EOTA.Meta
  local points = selected.Missions.RescuePoints
  local rank, index = Missions.Rank(points)
  local next_rank = Missions.RANKS[index + 1]
  return {
    Rank = rank, Current = points, CurrentPoints = points, Slots = rank.Slots,
    Next = next_rank, NextRank = next_rank,
    Remaining = next_rank ~= nil and math.max(0, next_rank.Points - points) or 0,
    RemainingPoints = next_rank ~= nil and math.max(0, next_rank.Points - points) or 0
  }
end

function Missions.Preferences(meta)
  local selected = meta or SV.EOTA.Meta
  return selected.Preferences
end

function Missions.PostCompletionPreference(meta)
  return Missions.Preferences(meta).MissionPostCompletion
end

function Missions.AcceptedAt(zone_id, segment, floor, meta)
  local selected = meta or SV.EOTA.Meta
  local matches = {}
  for index = 1, #selected.Missions.Jobs do
    local job = selected.Missions.Jobs[index]
    if job.Status == 'accepted' and job.ZoneId == zone_id and
        job.Segment == segment and job.Floor == floor then
      matches[#matches + 1] = job
    end
  end
  return matches
end

function Missions.ValidateResources()
  for index = 1, #Missions.RESOURCE_KEYS do
    local key = Missions.RESOURCE_KEYS[index]
    assert(type(STRINGS.MapStrings[key]) == 'string' and
      #STRINGS.MapStrings[key] >= 2, 'missing mission resource ' .. key)
  end
  return true
end

function Missions.NormalEntries()
  local newest = 0
  for index = 1, #Campaign.DUNGEONS do
    if Campaign.IsUnlocked(Campaign.DUNGEONS[index].Id) then newest = index end
  end
  local entries = {}
  for index = math.max(1, newest - 3), newest - 1 do
    if Campaign.DUNGEONS[index] ~= nil then
      entries[#entries + 1] = Campaign.DUNGEONS[index]
    end
  end
  return entries, newest
end

function Missions.ExtremeEntries()
  local entries = {}
  for index = 1, #Campaign.SECRET_DUNGEONS do
    local entry = Campaign.SECRET_DUNGEONS[index]
    if entry.Challenge == true and Missions.SECRET_FLOORS[entry.Id] ~= nil and
        Campaign.IsUnlocked(entry.Id) then
      entries[#entries + 1] = entry
    end
  end
  return entries
end

local function target_range(entry, class)
  local total = entry.RouteKind == 'main' and entry.Index * 10 or
    Missions.SECRET_FLOORS[entry.Id]
  assert(is_integer(total) and total >= 3,
    'missing mission floor contract for ' .. tostring(entry.Id))
  local last_regular = total - 1
  local first = class == 'extreme' and math.max(2, math.ceil(last_regular * 0.60)) or
    math.max(2, math.ceil(last_regular * 0.45))
  return first, last_regular
end

local function reward_for(entry, floor, class, random)
  local item_pool = class == 'extreme' and
    Missions.EXTREME_ITEMS or Missions.NORMAL_ITEMS
  local item_id = item_pool[next_random(random, #item_pool)]
  if class == 'extreme' then
    if next_random(random, 100) <=
        Missions.EMPOWERMENT_SEED_REWARD_RATE_PERCENT then
      item_id = 'seed_empowerment'
    end
    return {
      Money = 3000 + entry.Depth * 1500 + floor * 150,
      ItemId = item_id,
      Amount = item_id == 'loot_nugget' and 2 or 1
    }, 55 + entry.Depth * 10
  end
  local money = 200 + entry.Index * 125 + floor * 25
  if next_random(random, 3) == 1 then
    return { Money = money, ItemId = nil, Amount = 0 }, 10 + entry.Index * 2
  end
  return { Money = money, ItemId = item_id, Amount = 1 }, 12 + entry.Index * 2
end

local function occupied_locations(jobs)
  local occupied = {}
  for index = 1, #jobs do
    local job = jobs[index]
    occupied[job.ZoneId .. ':' .. tostring(job.Segment) .. ':' ..
      tostring(job.Floor)] = true
  end
  return occupied
end

local function create_job(meta, revision, entry, class, random, occupied)
  local first, last = target_range(entry, class)
  local floor = nil
  for _ = 1, last - first + 1 do
    local candidate = first + next_random(random, last - first + 1) - 1
    local key = entry.Id .. ':0:' .. tostring(candidate)
    if not occupied[key] then
      floor = candidate
      occupied[key] = true
      break
    end
  end
  if floor == nil then return nil end
  local reward, points = reward_for(entry, floor, class, random)
  local target_index = next_random(random, #Missions.TARGET_SPECIES)
  local client_index = ((target_index + next_random(random,
    #Missions.TARGET_SPECIES - 1) - 1) % #Missions.TARGET_SPECIES) + 1
  local job = {
    Id = meta.Missions.NextJobId,
    Revision = revision,
    Class = class,
    Objective = 'rescue',
    ZoneId = entry.Id,
    Segment = 0,
    Floor = floor,
    Client = Missions.TARGET_SPECIES[client_index],
    Target = Missions.TARGET_SPECIES[target_index],
    Difficulty = class == 'extreme' and 10 + entry.Depth or
      math.max(1, entry.Index),
    RescuePoints = points,
    Reward = reward,
    Status = 'offered'
  }
  meta.Missions.NextJobId = meta.Missions.NextJobId + 1
  return job
end

function Missions.Refresh(meta, force)
  local selected = meta or SV.EOTA.Meta
  local missions = selected.Missions
  assert(type(missions) == 'table', 'mission state is missing')
  if not force and missions.BoardRevision > 0 and
      missions.LastRefreshAttemptSequence == selected.LastSettledAttemptSequence then
    return false
  end

  local retained = {}
  for index = 1, #missions.Jobs do
    local job = missions.Jobs[index]
    if job.Status ~= 'offered' then retained[#retained + 1] = job end
  end
  missions.Jobs = retained
  missions.BoardRevision = missions.BoardRevision + 1
  missions.BoardSeed = board_seed(selected, missions.BoardRevision)
  missions.LastRefreshAttemptSequence = selected.LastSettledAttemptSequence

  local normal = Missions.NormalEntries()
  local extreme = Missions.ExtremeEntries()
  local rank = Missions.Rank(missions.RescuePoints)
  local random = { Value = missions.BoardSeed }
  local occupied = occupied_locations(retained)
  local desired = rank.Slots
  local offered = 0
  local attempts = 0
  while offered < desired and attempts < desired * 12 do
    attempts = attempts + 1
    local use_extreme = #extreme > 0 and (#normal == 0 or attempts % 3 == 0)
    local pool = use_extreme and extreme or normal
    local class = use_extreme and 'extreme' or 'normal'
    if #pool == 0 then pool, class = extreme, 'extreme' end
    if #pool == 0 then break end
    local entry = pool[next_random(random, #pool)]
    local job = create_job(selected, missions.BoardRevision, entry,
      class, random, occupied)
    if job ~= nil then
      missions.Jobs[#missions.Jobs + 1] = job
      offered = offered + 1
    end
  end
  table.sort(missions.Jobs, function(left, right) return left.Id < right.Id end)
  local valid, err = State.ValidateMeta(selected)
  assert(valid, err)
  return true
end

function Missions.EnsureBoard()
  local ok, err = State.Ensure()
  assert(ok, err)
  local meta = SV.EOTA.Meta
  if meta.FacilityLevels.Noctowl < 1 then return false, 'locked' end
  local changed = Missions.Refresh(meta, false)
  if changed then
    EOTA.HubNeedsSave = true
    PrintInfo('[EOTA] mission_board_refreshed revision=' ..
      tostring(meta.Missions.BoardRevision) .. ' jobs=' ..
      tostring(#meta.Missions.Jobs) .. ' frontier_excluded=true')
  end
  return true, changed
end

function Missions.Find(id, meta)
  local selected = meta or SV.EOTA.Meta
  for index = 1, #selected.Missions.Jobs do
    local job = selected.Missions.Jobs[index]
    if job.Id == id then return job, index end
  end
  return nil, nil
end

function Missions.ActiveCount(zone_id, meta)
  local selected = meta or SV.EOTA.Meta
  if selected == nil or selected.Missions == nil or
      type(selected.Missions.Jobs) ~= 'table' then return 0 end
  local count = 0
  for index = 1, #selected.Missions.Jobs do
    local job = selected.Missions.Jobs[index]
    if job.Status == 'accepted' and job.ZoneId == zone_id then
      count = count + 1
    end
  end
  return count
end

function Missions.HeldCount(meta)
  local selected = meta or SV.EOTA.Meta
  local count = 0
  for index = 1, #selected.Missions.Jobs do
    if selected.Missions.Jobs[index].Status ~= 'offered' then
      count = count + 1
    end
  end
  return count
end

function Missions.AcceptMany(ids)
  if type(ids) ~= 'table' or #ids == 0 then
    return false, 'empty_selection'
  end
  local jobs = {}
  local seen = {}
  for index = 1, #ids do
    local id = tonumber(ids[index])
    if id == nil or seen[id] then return false, 'invalid_selection' end
    local job = Missions.Find(id)
    if job == nil or job.Status ~= 'offered' then
      return false, 'not_offered'
    end
    seen[id] = true
    jobs[index] = job
  end
  local rank = Missions.Rank(SV.EOTA.Meta.Missions.RescuePoints)
  if Missions.HeldCount() + #jobs > rank.Slots then
    return false, 'capacity'
  end

  Recovery.BackupMainSave('accept_missions_' .. tostring(#jobs))
  for index = 1, #jobs do jobs[index].Status = 'accepted' end
  local valid, err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, err)
  GAME:GroundSave()
  return true, jobs
end

function Missions.Accept(id)
  local accepted, result = Missions.AcceptMany({ id })
  if not accepted then return false, result end
  return true, result[1]
end

function Missions.Abandon(id)
  local job, index = Missions.Find(id)
  if job == nil or job.Status ~= 'accepted' then return false, 'not_active' end
  Recovery.BackupMainSave('abandon_mission_' .. tostring(id))
  table.remove(SV.EOTA.Meta.Missions.Jobs, index)
  local valid, err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, err)
  GAME:GroundSave()
  return true, job
end

function Missions.MarkCompleted(id)
  local job = Missions.Find(id)
  if job == nil or job.Status ~= 'accepted' then return false end
  job.Status = 'completed'
  PrintInfo('[EOTA] mission_completed id=' .. tostring(id) ..
    ' dungeon=' .. job.ZoneId .. ' floor=' .. tostring(job.Floor))
  return true
end

local function bag_can_accept(reward)
  local data = _DATA:GetItem(reward.ItemId)
  local maximum = math.max(1, tonumber(data.MaxStack) or 1)
  local remaining = reward.Amount
  if maximum > 1 then
    for slot = 0, GAME:GetPlayerBagCount() - 1 do
      local existing = GAME:GetPlayerBagItem(slot)
      if existing.ID == reward.ItemId and existing.Cursed ~= true then
        remaining = remaining - math.max(0,
          maximum - (tonumber(existing.Amount) or 0))
        if remaining <= 0 then return true end
      end
    end
  end
  local free_slots = GAME:GetPlayerBagLimit() -
    GAME:GetPlayerBagCount() - GAME:GetPlayerEquippedCount()
  return math.ceil(remaining / maximum) <= math.max(0, free_slots)
end

local function give_reward_item(reward, meta)
  if reward.ItemId == nil then return 'none', 0 end
  if bag_can_accept(reward) then
    GAME:GivePlayerItem(reward.ItemId, reward.Amount, false)
    return 'bag', 0
  end
  if reward.ItemId == 'seed_empowerment' then
    GAME:GivePlayerStorageItem(reward.ItemId, reward.Amount, false)
    return 'storage', 0
  end
  local Facilities = require 'echoes_of_the_abyss.facilities'
  local capacity = Facilities.GetStorageCapacity(meta)
  if capacity < 0 or
      GAME:GetPlayerStorageCount() + reward.Amount <= capacity then
    GAME:GivePlayerStorageItem(reward.ItemId, reward.Amount, false)
    return 'storage', 0
  end
  local unit = RogueEssence.Dungeon.InvItem(reward.ItemId, false, 1)
  local value = unit:GetSellValue() * reward.Amount
  GAME:AddToPlayerMoney(value)
  return 'sold', value
end

local function copy_job(job)
  return {
    Id = job.Id,
    Revision = job.Revision,
    Class = job.Class,
    Objective = job.Objective,
    ZoneId = job.ZoneId,
    Segment = job.Segment,
    Floor = job.Floor,
    Client = job.Client,
    Target = job.Target,
    Difficulty = job.Difficulty,
    RescuePoints = job.RescuePoints,
    Reward = {
      Money = job.Reward.Money,
      ItemId = job.Reward.ItemId,
      Amount = job.Reward.Amount
    },
    Status = 'completed'
  }
end

local function settle_completed(meta, attempt_sequence, only_id)
  local completed = {}
  for index = 1, #meta.Missions.Jobs do
    local job = meta.Missions.Jobs[index]
    if job.Status == 'completed' and
        (only_id == nil or job.Id == only_id) then
      completed[#completed + 1] = job
    end
  end
  table.sort(completed, function(left, right) return left.Id < right.Id end)
  if #completed == 0 then return false, {} end

  local settled = {}
  local settled_ids = {}
  for index = 1, #completed do
    local job = completed[index]
    local before_points = meta.Missions.RescuePoints
    local before_rank = rank_index(before_points)
    if job.Reward.Money > 0 then GAME:AddToPlayerMoney(job.Reward.Money) end
    local delivery, sold = give_reward_item(job.Reward, meta)
    meta.Missions.RescuePoints = before_points + job.RescuePoints
    local after_rank = rank_index(meta.Missions.RescuePoints)
    local report = {
      JobId = job.Id,
      AttemptSequence = attempt_sequence,
      Job = copy_job(job),
      Delivery = delivery,
      Sold = sold,
      RescuePointsBefore = before_points,
      RescuePointsAfter = meta.Missions.RescuePoints,
      RankBefore = Missions.RANKS[before_rank].Id,
      RankAfter = Missions.RANKS[after_rank].Id
    }
    meta.PendingRewardReports[#meta.PendingRewardReports + 1] = report
    settled[#settled + 1] = report
    settled_ids[job.Id] = true
  end

  local retained = {}
  for index = 1, #meta.Missions.Jobs do
    local job = meta.Missions.Jobs[index]
    if not settled_ids[job.Id] then retained[#retained + 1] = job end
  end
  meta.Missions.Jobs = retained
  return true, settled
end

function Missions.SettleCompleted(attempt_sequence, backup)
  local meta = SV.EOTA.Meta
  local has_completed = false
  for index = 1, #meta.Missions.Jobs do
    if meta.Missions.Jobs[index].Status == 'completed' then
      has_completed = true
      break
    end
  end
  if not has_completed then return false, {} end
  if backup == true then
    Recovery.BackupMainSave('settle_completed_missions')
  end
  local changed, reports = settle_completed(meta, attempt_sequence, nil)
  local valid, err = State.ValidateMeta(meta)
  assert(valid, err)
  EOTA.HubNeedsSave = true
  PrintInfo('[EOTA] missions_settled count=' .. tostring(#reports) ..
    ' attempt=' .. tostring(attempt_sequence or 'legacy') ..
    ' pending_reports=' .. tostring(#meta.PendingRewardReports))
  return changed, reports
end

function Missions.Claim(id)
  local meta = SV.EOTA.Meta
  local job = Missions.Find(id, meta)
  if job == nil or job.Status ~= 'completed' then
    return false, 'not_completed'
  end
  Recovery.BackupMainSave('claim_mission_' .. tostring(id))
  local claimed, reports = settle_completed(meta, nil, id)
  assert(claimed and #reports == 1, 'completed mission settlement failed')
  local valid, err = State.ValidateMeta(meta)
  assert(valid, err)
  GAME:GroundSave()
  local report = reports[1]
  return true, {
    Job = report.Job,
    Delivery = report.Delivery,
    Sold = report.Sold,
    RankUp = report.RankAfter ~= report.RankBefore,
    Rank = Missions.RANKS[rank_index(report.RescuePointsAfter)]
  }
end

local function reward_text(reward)
  local money = reward.Money > 0 and
    STRINGS:FormatKey('MONEY_AMOUNT', reward.Money) or nil
  if reward.ItemId == nil then return text('Mission_Reward_Money', money) end
  local item = RogueEssence.Dungeon.InvItem(
    reward.ItemId, false, reward.Amount):GetDisplayName()
  if money ~= nil then return text('Mission_Reward_Both', money, item) end
  return text('Mission_Reward_Item', item)
end

local function job_label(job)
  local status = text('Mission_Board_' ..
    (job.Status == 'offered' and 'Offer' or
      (job.Status == 'accepted' and 'Accepted' or 'Completed')))
  return text('Mission_Board_Job', status, Campaign.ZoneName(job.ZoneId),
    tostring(job.Floor))
end

local function show_job(job)
  local target = _DATA:GetMonster(job.Target).Name:ToLocal()
  local class = text(job.Class == 'extreme' and
    'Mission_Class_Extreme' or 'Mission_Class_Normal')
  UI:WaitShowDialogue(text('Mission_Detail', target,
    Campaign.ZoneName(job.ZoneId), tostring(job.Floor), class,
    reward_text(job.Reward), tostring(job.RescuePoints)))
end

function Missions.ShowBoard()
  local MissionBoardMenu = require 'echoes_of_the_abyss.mission_board_menu'
  local unlocked = Missions.EnsureBoard()
  assert(unlocked, 'mission board is locked')
  local meta = SV.EOTA.Meta
  local default_index = 1
  local changed = false
  while true do
    local offered = {}
    for index = 1, #meta.Missions.Jobs do
      local job = meta.Missions.Jobs[index]
      if job.Status == 'offered' then offered[#offered + 1] = job end
    end
    if #offered == 0 then
      UI:WaitShowDialogue(text('Mission_Board_Empty'))
      return changed, changed and 'updated' or 'empty'
    end
    default_index = math.max(1, math.min(default_index, #offered))
    local action
    action, default_index = MissionBoardMenu.Select(
      offered, default_index, 'board')
    if action == nil or action.Kind == 'cancel' then
      return changed, changed and 'updated' or 'cancelled'
    end

    if action.Kind == 'batch' then
      local ids = {}
      for index = 1, #action.Indices do
        local job = offered[action.Indices[index]]
        assert(job ~= nil and job.Status == 'offered',
          'mission batch menu returned an unavailable job')
        ids[index] = job.Id
      end
      UI:ChoiceMenuYesNo(text('Mission_Accept_Many_Confirm',
        tostring(#ids)), true)
      UI:WaitForChoice()
      if UI:ChoiceResult() then
        local accepted, result = Missions.AcceptMany(ids)
        if accepted then
          changed = true
          UI:WaitShowDialogue(text('Mission_Accepted_Many_Message',
            tostring(#ids)))
        elseif result == 'capacity' then
          local rank = Missions.Rank(meta.Missions.RescuePoints)
          UI:WaitShowDialogue(text('Mission_Capacity_Full',
            tostring(rank.Slots)))
        else
          assert(false, result)
        end
      end
    else
      local job = offered[action.Index]
      assert(job ~= nil, 'mission board returned an unavailable job')
      UI:ChoiceMenuYesNo(text('Mission_Accept_Confirm'), true)
      UI:WaitForChoice()
      if UI:ChoiceResult() then
        local accepted, result = Missions.Accept(job.Id)
        if accepted then
          changed = true
          UI:WaitShowDialogue(text('Mission_Accepted_Message'))
        elseif result == 'capacity' then
          local rank = Missions.Rank(meta.Missions.RescuePoints)
          UI:WaitShowDialogue(text('Mission_Capacity_Full',
            tostring(rank.Slots)))
        else
          assert(false, result)
        end
      end
    end
  end
end

function Missions.ShowAccepted(read_only)
  local MissionBoardMenu = require 'echoes_of_the_abyss.mission_board_menu'
  local ok, err = State.Ensure()
  assert(ok, err)
  if SV.EOTA.Meta.FacilityLevels.Noctowl < 1 then
    return false, 'locked'
  end
  local default_index = 1
  local changed = false
  while true do
    local active = {}
    for index = 1, #SV.EOTA.Meta.Missions.Jobs do
      local job = SV.EOTA.Meta.Missions.Jobs[index]
      if job.Status ~= 'offered' then active[#active + 1] = job end
    end
    if #active == 0 then
      UI:WaitShowDialogue(text('Mission_Active_Empty'))
      return changed, changed and 'updated' or 'empty'
    end
    default_index = math.max(1, math.min(default_index, #active))
    local action
    action, default_index = MissionBoardMenu.Select(
      active, default_index, 'active')
    if action == nil or action.Kind == 'cancel' then
      return changed, changed and 'updated' or 'cancelled'
    end
    local job = active[action.Index]
    assert(job ~= nil, 'active mission menu returned an unavailable job')
    if job.Status == 'completed' then
      UI:WaitShowDialogue(text('Mission_Completed_Return'))
    elseif read_only == true then
      show_job(job)
    else
      UI:ChoiceMenuYesNo(text('Mission_Abandon_Confirm'), false)
      UI:WaitForChoice()
      if UI:ChoiceResult() then
        local abandoned, result = Missions.Abandon(job.Id)
        assert(abandoned, result)
        changed = true
        default_index = math.min(default_index, math.max(1, #active - 1))
        UI:WaitShowDialogue(text('Mission_Abandoned_Message'))
      end
    end
  end
end

local function delivery_text(report)
  if report.Delivery == 'storage' then
    return text('Mission_Reward_Delivery_Storage',
      reward_text(report.Job.Reward))
  end
  if report.Delivery == 'sold' then
    return text('Mission_Reward_Delivery_Sold',
      reward_text(report.Job.Reward),
      STRINGS:FormatKey('MONEY_AMOUNT', report.Sold))
  end
  return text('Mission_Reward_Delivery_Bag',
    reward_text(report.Job.Reward))
end

local function present_original_report(report)
  local client_name = _DATA:GetMonster(report.Job.Client).Name:ToLocal()
  local target_name = _DATA:GetMonster(report.Job.Target).Name:ToLocal()
  if Missions.Preferences().MissionThanks then
    UI:SetSpeaker(client_name, true, report.Job.Client, 0, 'normal',
      Gender.Unknown)
    UI:SetSpeakerEmotion('Happy', false)
    UI:WaitShowDialogue(text('Mission_Reward_Thanks', target_name))
  end
  SOUND:PlayFanfare('Fanfare/Treasure')
  UI:WaitShowDialogue(delivery_text(report))
  UI:WaitShowDialogue(text('Mission_Reward_Points',
    tostring(report.Job.RescuePoints),
    tostring(report.RescuePointsAfter)))
  if report.RankAfter ~= report.RankBefore then
    UI:WaitShowDialogue(text('Mission_Rank_Up',
      text('Mission_Rank_' .. report.RankAfter)))
  end
end

local function present_compact_reports(reports)
  UI:ResetSpeaker(false)
  SOUND:PlayFanfare('Fanfare/Treasure')
  UI:WaitShowDialogue(text('Mission_Reward_Compact_Header',
    tostring(#reports)))
  local lines = {}
  local total_money = 0
  local total_points = 0
  for index = 1, #reports do
    local report = reports[index]
    local target_name = _DATA:GetMonster(report.Job.Target).Name:ToLocal()
    lines[#lines + 1] = text('Mission_Reward_Compact_Line',
      target_name, Campaign.ZoneName(report.Job.ZoneId),
      reward_text(report.Job.Reward), tostring(report.Job.RescuePoints))
    total_money = total_money + report.Job.Reward.Money + report.Sold
    total_points = total_points + report.Job.RescuePoints
    if #lines == 4 or index == #reports then
      UI:WaitShowDialogue(table.concat(lines, '\n'))
      lines = {}
    end
  end
  UI:WaitShowDialogue(text('Mission_Reward_Compact_Total',
    tostring(#reports), STRINGS:FormatKey('MONEY_AMOUNT', total_money),
    tostring(total_points),
    tostring(reports[#reports].RescuePointsAfter)))
  local last_rank = reports[#reports].RankAfter
  local first_rank = reports[1].RankBefore
  if last_rank ~= first_rank then
    UI:WaitShowDialogue(text('Mission_Rank_Up',
      text('Mission_Rank_' .. last_rank)))
  end
end

function Missions.PresentPendingRewards()
  local ok, err = State.Ensure()
  assert(ok, err)
  local meta = SV.EOTA.Meta
  local reports = meta.PendingRewardReports
  if #reports == 0 then return false end
  if meta.Preferences.MissionRewardStyle == 'compact' then
    present_compact_reports(reports)
  else
    for index = 1, #reports do
      present_original_report(reports[index])
    end
  end
  UI:ResetSpeaker(false)
  meta.PendingRewardReports = {}
  local valid, validation_err = State.ValidateMeta(meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  PrintInfo('[EOTA] mission_reward_reports_acknowledged count=' ..
    tostring(#reports) .. ' style=' ..
    tostring(meta.Preferences.MissionRewardStyle))
  return true
end

return Missions
