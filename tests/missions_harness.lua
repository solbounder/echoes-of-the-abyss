local unlocked = {}
local main = {}
for index = 1, 5 do
  main[index] = {
    Id = 'eota_main_' .. tostring(index), Index = index, Depth = index,
    Level = index * 10, RouteKind = 'main'
  }
end
local secret = {
  { Id = 'eota_tiny_tunnel', Depth = 2, Level = 5,
    RouteKind = 'secret', Challenge = true },
  { Id = 'eota_fertile_valley', Depth = 3, Level = 30,
    RouteKind = 'secret', Challenge = false },
  { Id = 'eota_wayward_wetlands', Depth = 5, Level = 20,
    RouteKind = 'secret', Challenge = true }
}

package.loaded['echoes_of_the_abyss.campaign'] = {
  DUNGEONS = main,
  SECRET_DUNGEONS = secret,
  IsUnlocked = function(id) return unlocked[id] == true end,
  Get = function(id)
    for _, entry in ipairs(main) do if entry.Id == id then return entry end end
    for _, entry in ipairs(secret) do if entry.Id == id then return entry end end
  end,
  ZoneName = function(id) return id end
}

local backups = 0
package.loaded['echoes_of_the_abyss.recovery'] = {
  BackupMainSave = function() backups = backups + 1 return true end
}
package.loaded['echoes_of_the_abyss.dialogue'] = { SetSpeaker = function() end }
package.loaded['echoes_of_the_abyss.facilities'] = {
  GetStorageCapacity = function(meta) return meta.StorageCapacity end
}

local function valid(meta)
  local jobs = meta.Missions.Jobs
  local seen = {}
  local previous = 0
  for index = 1, #jobs do
    local job = jobs[index]
    local key = job.ZoneId .. ':' .. tostring(job.Segment) .. ':' .. tostring(job.Floor)
    if job.Id <= previous or seen[key] then return false, 'invalid jobs' end
    seen[key] = true
    previous = job.Id
  end
  return true
end

package.loaded['echoes_of_the_abyss.state'] = {
  ValidateMeta = valid,
  Ensure = function() return true end
}

local Missions = require 'echoes_of_the_abyss.missions'
local cases = 0
PrintInfo = function() end

local rank_status = Missions.RankStatus({ Missions = { RescuePoints = 699 } })
assert(rank_status.Rank.Id == 'gold' and
  rank_status.NextRank.Id == 'platinum' and rank_status.RemainingPoints == 1 and
  rank_status.Slots == 6)
rank_status = Missions.RankStatus({ Missions = { RescuePoints = 2500 } })
assert(rank_status.Rank.Id == 'master' and rank_status.NextRank == nil and
  rank_status.RemainingPoints == 0 and rank_status.Slots == 8)
cases = cases + 1

local function new_meta()
  return {
    TotalVictories = 1, LastSettledAttemptSequence = 1,
    FacilityLevels = { Noctowl = 1 }, StorageCapacity = 0,
    Preferences = { MissionRewardStyle = 'original', MissionPostCompletion = 'ask',
      MissionThanks = true },
    PendingRewardReports = {},
    Missions = {
      RescuePoints = 0, NextJobId = 1, BoardRevision = 0, BoardSeed = 0,
      LastRefreshAttemptSequence = 0, Jobs = {}
    }
  }
end

local function snapshot(meta)
  local values = {}
  for index = 1, #meta.Missions.Jobs do
    local job = meta.Missions.Jobs[index]
    values[index] = table.concat({ job.Id, job.Revision, job.Class, job.ZoneId,
      job.Floor, job.Target, job.Reward.Money, job.Reward.ItemId or '-',
      job.Reward.Amount, job.Status }, ':')
  end
  return table.concat(values, '|')
end

unlocked[main[1].Id] = true
local eligible, newest = Missions.NormalEntries()
assert(newest == 1 and #eligible == 0)
cases = cases + 1

unlocked[main[2].Id] = true
eligible, newest = Missions.NormalEntries()
assert(newest == 2 and #eligible == 1 and eligible[1].Id == main[1].Id)
cases = cases + 1

unlocked[main[3].Id] = true
unlocked[main[4].Id] = true
eligible, newest = Missions.NormalEntries()
assert(newest == 4 and #eligible == 3 and eligible[1].Id == main[1].Id and
  eligible[3].Id == main[3].Id)
cases = cases + 1

unlocked[main[5].Id] = true
eligible, newest = Missions.NormalEntries()
assert(newest == 5 and #eligible == 3 and eligible[1].Id == main[2].Id and
  eligible[3].Id == main[4].Id)
cases = cases + 1

unlocked[secret[1].Id] = true
unlocked[secret[2].Id] = true
local extremes = Missions.ExtremeEntries()
assert(#extremes == 1 and extremes[1].Id == secret[1].Id)
unlocked[secret[3].Id] = true
extremes = Missions.ExtremeEntries()
assert(#extremes == 2 and extremes[2].Id == secret[3].Id)
cases = cases + 1

local left, right = new_meta(), new_meta()
assert(Missions.Refresh(left, true) and Missions.Refresh(right, true))
assert(#left.Missions.Jobs == 4 and snapshot(left) == snapshot(right))
for _, job in ipairs(left.Missions.Jobs) do
  assert(job.ZoneId ~= main[5].Id)
  if job.Class == 'extreme' then
    local floors = Missions.SECRET_FLOORS[job.ZoneId]
    assert(floors ~= nil and job.Floor >= math.ceil((floors - 1) * 0.60) and
      job.Floor < floors)
  else
    assert(job.Floor >= math.ceil((main[tonumber(string.match(
      job.ZoneId, '(%d+)$'))].Index * 10 - 1) * 0.45))
  end
end
cases = cases + 1

local rare_probe = new_meta()
local found_empowerment = false
for attempt = 1, 2000 do
  rare_probe.LastSettledAttemptSequence = attempt
  assert(Missions.Refresh(rare_probe, true))
  for _, job in ipairs(rare_probe.Missions.Jobs) do
    if job.Class == 'extreme' and
        job.Reward.ItemId == 'seed_empowerment' then
      found_empowerment = true
      break
    end
  end
  if found_empowerment then break end
end
assert(found_empowerment)
cases = cases + 1

left.Missions.Jobs[1].Status = 'accepted'
local kept_id = left.Missions.Jobs[1].Id
left.LastSettledAttemptSequence = 2
assert(Missions.Refresh(left, false))
local kept = Missions.Find(kept_id, left)
assert(kept ~= nil and kept.Status == 'accepted' and
  left.Missions.LastRefreshAttemptSequence == 2 and #left.Missions.Jobs == 5)
assert(not Missions.Refresh(left, false))
cases = cases + 1

local rank = Missions.Rank(0)
assert(rank.Id == 'bronze')
rank = Missions.Rank(99)
assert(rank.Id == 'bronze')
rank = Missions.Rank(100)
assert(rank.Id == 'silver')
rank = Missions.Rank(2500)
assert(rank.Id == 'master')
cases = cases + 1

local money = 0
local bag_items, storage_items, saves = 0, 0, 0
local bag_count, bag_limit, storage_count = 0, 1, 0
local bag_entries = {}
_DATA = {
  GetItem = function(_, id)
    return { MaxStack = id == 'berry_oran' and 10 or 1 }
  end
}
RogueEssence = { Dungeon = {
  InvItem = function(id, cursed, amount)
    return {
      ID = id, Amount = amount,
      GetSellValue = function() return 400 * amount end,
      GetDisplayName = function() return id end
    }
  end
} }
GAME = {
  GetPlayerBagCount = function() return bag_count end,
  GetPlayerEquippedCount = function() return 0 end,
  GetPlayerBagLimit = function() return bag_limit end,
  GetPlayerBagItem = function(_, slot) return bag_entries[slot + 1] end,
  GivePlayerItem = function(_, _, amount) bag_items = bag_items + amount end,
  GetPlayerStorageItemCount = function() return 0 end,
  GetPlayerStorageCount = function() return storage_count end,
  GivePlayerStorageItem = function(_, _, amount)
    storage_items = storage_items + amount
  end,
  AddToPlayerMoney = function(_, value) money = money + value end,
  GroundSave = function() saves = saves + 1 end
}

local function completed(meta, id, item_id, amount)
  meta.Missions.Jobs = {{
    Id = id, Revision = 1, Class = 'normal', Objective = 'rescue',
    ZoneId = main[2].Id, Segment = 0, Floor = 12,
    Client = 'pidgey', Target = 'caterpie', Difficulty = 2,
    RescuePoints = 25,
    Reward = { Money = 500, ItemId = item_id or 'seed_reviver',
      Amount = amount or 1 },
    Status = 'completed'
  }}
  meta.Missions.NextJobId = id + 1
end

SV = { EOTA = { Meta = new_meta() } }
EOTA = {}
completed(SV.EOTA.Meta, 20)
local claimed, result = Missions.Claim(20)
assert(claimed and result.Delivery == 'bag' and bag_items == 1 and
  money == 500 and SV.EOTA.Meta.Missions.RescuePoints == 25 and saves == 1 and
  #SV.EOTA.Meta.PendingRewardReports == 1)
cases = cases + 1

SV.EOTA.Meta = new_meta()
SV.EOTA.Meta.StorageCapacity = 2
completed(SV.EOTA.Meta, 21)
bag_count, bag_limit, storage_count = 1, 1, 0
claimed, result = Missions.Claim(21)
assert(claimed and result.Delivery == 'storage' and storage_items == 1 and
  money == 1000 and saves == 2 and
  #SV.EOTA.Meta.PendingRewardReports == 1)
cases = cases + 1

SV.EOTA.Meta = new_meta()
SV.EOTA.Meta.StorageCapacity = 1
completed(SV.EOTA.Meta, 22)
bag_count, bag_limit, storage_count = 1, 1, 1
claimed, result = Missions.Claim(22)
assert(claimed and result.Delivery == 'sold' and result.Sold == 400 and
  money == 1900 and saves == 3 and backups == 3 and
  #SV.EOTA.Meta.PendingRewardReports == 1)
cases = cases + 1

SV.EOTA.Meta = new_meta()
SV.EOTA.Meta.StorageCapacity = 0
completed(SV.EOTA.Meta, 23, 'berry_oran', 2)
bag_count, bag_limit, storage_count = 1, 1, 0
bag_entries = {{ ID = 'berry_oran', Cursed = false, Amount = 8 }}
claimed, result = Missions.Claim(23)
assert(claimed and result.Delivery == 'bag' and bag_items == 3 and
  storage_items == 1 and money == 2400 and saves == 4 and backups == 4 and
  #SV.EOTA.Meta.PendingRewardReports == 1)
cases = cases + 1

SV.EOTA.Meta = new_meta()
SV.EOTA.Meta.StorageCapacity = 2
completed(SV.EOTA.Meta, 24, 'loot_nugget', 2)
bag_count, bag_limit, storage_count = 1, 1, 1
bag_entries = {{ ID = 'seed_reviver', Cursed = false, Amount = 1 }}
claimed, result = Missions.Claim(24)
assert(claimed and result.Delivery == 'sold' and result.Sold == 800 and
  storage_items == 1 and money == 3700 and saves == 5 and backups == 5 and
  #SV.EOTA.Meta.PendingRewardReports == 1)
cases = cases + 1

SV.EOTA.Meta = new_meta()
SV.EOTA.Meta.Missions.Jobs = {
  { Id = 30, ZoneId = main[2].Id, Segment = 0, Floor = 3,
    Status = 'accepted' },
  { Id = 31, ZoneId = main[2].Id, Segment = 0, Floor = 4,
    Status = 'accepted' },
  { Id = 32, ZoneId = main[3].Id, Segment = 0, Floor = 5,
    Status = 'offered' }
}
SV.EOTA.Meta.Missions.NextJobId = 33
assert(Missions.ActiveCount(main[2].Id) == 2 and
  Missions.ActiveCount(main[3].Id) == 0)
cases = cases + 1

local accepted, accept_result = Missions.AcceptMany({})
assert(not accepted and accept_result == 'empty_selection' and
  saves == 5 and backups == 5)
cases = cases + 1

accepted, accept_result = Missions.AcceptMany({ 32, 30 })
assert(not accepted and accept_result == 'not_offered' and
  SV.EOTA.Meta.Missions.Jobs[3].Status == 'offered' and
  saves == 5 and backups == 5)
cases = cases + 1

SV.EOTA.Meta.Missions.Jobs[1].Status = 'offered'
SV.EOTA.Meta.Missions.Jobs[2].Status = 'offered'
accepted, accept_result = Missions.AcceptMany({ 30, 31, 32 })
assert(accepted and #accept_result == 3 and
  Missions.ActiveCount(main[2].Id) == 2 and
  Missions.ActiveCount(main[3].Id) == 1 and
  saves == 6 and backups == 6)
cases = cases + 1

SV.EOTA.Meta.Missions.Jobs[#SV.EOTA.Meta.Missions.Jobs + 1] = {
  Id = 33, ZoneId = main[4].Id, Segment = 0, Floor = 6,
  Status = 'offered'
}
SV.EOTA.Meta.Missions.Jobs[#SV.EOTA.Meta.Missions.Jobs + 1] = {
  Id = 34, ZoneId = main[4].Id, Segment = 0, Floor = 7,
  Status = 'offered'
}
SV.EOTA.Meta.Missions.NextJobId = 35
accepted, accept_result = Missions.AcceptMany({ 33, 34 })
assert(not accepted and accept_result == 'capacity' and
  SV.EOTA.Meta.Missions.Jobs[4].Status == 'offered' and
  SV.EOTA.Meta.Missions.Jobs[5].Status == 'offered' and
  saves == 6 and backups == 6)
cases = cases + 1

SV.EOTA.Meta = new_meta()
local first = {
  Id = 40, Revision = 1, Class = 'normal', Objective = 'rescue',
  ZoneId = main[2].Id, Segment = 0, Floor = 12,
  Client = 'pidgey', Target = 'caterpie', Difficulty = 2,
  RescuePoints = 90,
  Reward = { Money = 100, ItemId = nil, Amount = 0 },
  Status = 'completed'
}
local second = {
  Id = 41, Revision = 1, Class = 'normal', Objective = 'rescue',
  ZoneId = main[3].Id, Segment = 0, Floor = 22,
  Client = 'cubone', Target = 'eevee', Difficulty = 3,
  RescuePoints = 20,
  Reward = { Money = 200, ItemId = nil, Amount = 0 },
  Status = 'completed'
}
SV.EOTA.Meta.Missions.Jobs = { first, second }
SV.EOTA.Meta.Missions.NextJobId = 42
local money_before_settlement = money
local settled, reports = Missions.SettleCompleted(9, false)
assert(settled and #reports == 2 and reports[1].JobId == 40 and
  reports[2].JobId == 41 and reports[1].AttemptSequence == 9 and
  reports[1].RankBefore == 'bronze' and reports[1].RankAfter == 'bronze' and
  reports[2].RankBefore == 'bronze' and reports[2].RankAfter == 'silver' and
  #SV.EOTA.Meta.Missions.Jobs == 0 and
  #SV.EOTA.Meta.PendingRewardReports == 2 and
  SV.EOTA.Meta.Missions.RescuePoints == 110 and
  money == money_before_settlement + 300 and EOTA.HubNeedsSave == true)
local money_after_settlement = money
local settled_again, repeated_reports = Missions.SettleCompleted(9, false)
assert(not settled_again and #repeated_reports == 0 and
  money == money_after_settlement and
  #SV.EOTA.Meta.PendingRewardReports == 2)
cases = cases + 1

SV.EOTA.Meta = new_meta()
completed(SV.EOTA.Meta, 50, nil, nil)
SV.EOTA.Meta.Missions.Jobs[1].Reward =
  { Money = 75, ItemId = nil, Amount = 0 }
local backups_before_legacy = backups
local legacy_settled, legacy_reports = Missions.SettleCompleted(nil, true)
assert(legacy_settled and #legacy_reports == 1 and
  legacy_reports[1].JobId == 50 and
  legacy_reports[1].AttemptSequence == nil and
  backups == backups_before_legacy + 1 and
  #SV.EOTA.Meta.Missions.Jobs == 0 and
  #SV.EOTA.Meta.PendingRewardReports == 1)
cases = cases + 1

SV.EOTA.Meta = new_meta()
SV.EOTA.Meta.StorageCapacity = 0
completed(SV.EOTA.Meta, 51, 'seed_empowerment', 1)
bag_count, bag_limit, storage_count = 1, 1, 99
bag_entries = {{ ID = 'seed_reviver', Cursed = false, Amount = 1 }}
local storage_before_seed = storage_items
local saves_before_seed = saves
local backups_before_seed = backups
claimed, result = Missions.Claim(51)
assert(claimed and result.Delivery == 'storage' and result.Sold == 0 and
  storage_items == storage_before_seed + 1 and
  saves == saves_before_seed + 1 and backups == backups_before_seed + 1)
cases = cases + 1

SV.EOTA.Meta = new_meta()
SV.EOTA.Meta.Missions.Jobs = {
  { Id = 60, ZoneId = main[2].Id, Segment = 0, Floor = 12,
    Status = 'accepted' },
  { Id = 61, ZoneId = main[2].Id, Segment = 0, Floor = 12,
    Status = 'completed' },
  { Id = 62, ZoneId = main[2].Id, Segment = 1, Floor = 12,
    Status = 'accepted' }
}
local floor_jobs = Missions.AcceptedAt(main[2].Id, 0, 12)
assert(#floor_jobs == 1 and floor_jobs[1].Id == 60 and
  #Missions.AcceptedAt(main[2].Id, 0, 13) == 0)
cases = cases + 1

local reward_dialogues, reward_speakers, reward_resets, reward_fanfares =
  {}, {}, 0, 0
STRINGS = {
  MapStrings = setmetatable({}, { __index = function(_, key) return key end }),
  Format = function(_, key, ...)
    local values = { ... }
    return key .. ( #values > 0 and ':' .. table.concat(values, '|') or '' )
  end,
  FormatKey = function(_, key, value) return key .. ':' .. tostring(value) end
}
_DATA.GetMonster = function(_, id)
  return { Name = { ToLocal = function() return 'monster_' .. id end } }
end
Gender = { Unknown = 0 }
UI = {
  SetSpeaker = function(_, name) reward_speakers[#reward_speakers + 1] = name end,
  SetSpeakerEmotion = function() end,
  WaitShowDialogue = function(_, value)
    reward_dialogues[#reward_dialogues + 1] = value
  end,
  ResetSpeaker = function() reward_resets = reward_resets + 1 end
}
SOUND = { PlayFanfare = function() reward_fanfares = reward_fanfares + 1 end }

local function reward_report(id)
  return {
    Job = {
      Id = id, Client = 'pidgey', Target = 'caterpie', ZoneId = main[2].Id,
      RescuePoints = 25,
      Reward = { Money = 500, ItemId = nil, Amount = 0 }
    },
    Delivery = 'bag', Sold = 0, RescuePointsAfter = id * 25,
    RankBefore = 'bronze', RankAfter = 'bronze'
  }
end

local function reset_reward_presentation(style, thanks, report_count)
  SV.EOTA.Meta = new_meta()
  SV.EOTA.Meta.Preferences.MissionRewardStyle = style
  SV.EOTA.Meta.Preferences.MissionThanks = thanks
  for index = 1, report_count do
    SV.EOTA.Meta.PendingRewardReports[index] = reward_report(index)
  end
  reward_dialogues, reward_speakers, reward_resets, reward_fanfares = {}, {}, 0, 0
end

local saves_before_rewards = saves
reset_reward_presentation('original', true, 1)
assert(Missions.PresentPendingRewards() and #reward_speakers == 1 and
  reward_speakers[1] == 'monster_pidgey' and
  reward_dialogues[1] == 'Mission_Reward_Thanks:monster_caterpie' and
  #SV.EOTA.Meta.PendingRewardReports == 0 and saves == saves_before_rewards + 1)
cases = cases + 1

reset_reward_presentation('original', false, 1)
assert(Missions.PresentPendingRewards() and #reward_speakers == 0 and
  reward_dialogues[1] ~= 'Mission_Reward_Thanks:monster_caterpie' and
  #SV.EOTA.Meta.PendingRewardReports == 0 and saves == saves_before_rewards + 2)
cases = cases + 1

reset_reward_presentation('compact', false, 2)
assert(Missions.PresentPendingRewards() and #reward_speakers == 0 and
  reward_dialogues[1] == 'Mission_Reward_Compact_Header:2' and
  #SV.EOTA.Meta.PendingRewardReports == 0 and saves == saves_before_rewards + 3)
cases = cases + 1

reset_reward_presentation('compact', true, 2)
assert(Missions.PresentPendingRewards() and #reward_speakers == 0 and
  reward_dialogues[1] == 'Mission_Reward_Compact_Header:2' and
  #SV.EOTA.Meta.PendingRewardReports == 0 and saves == saves_before_rewards + 4)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":1,"kind":"missions-core-v1",' ..
  '"passed":true,"cases":' .. tostring(cases) .. '}'
