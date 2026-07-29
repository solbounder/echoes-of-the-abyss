local salvage_calls = 0
local event_log = {}

package.loaded['echoes_of_the_abyss.recovery'] = {
  BackupMainSave = function() return true end
}
package.loaded['echoes_of_the_abyss.salvage'] = {
  Apply = function()
    salvage_calls = salvage_calls + 1
    event_log[#event_log + 1] = 'salvage'
    return { Capacity = 1, TotalDroppable = 0, RetainedCount = 0, LostCount = 0 }
  end
}

EOTA = {}
PrintInfo = function() end
RogueEssence = { Data = { GameProgress = { ResultType = {
  Cleared = 1, GaveUp = 2, Escaped = 3, Failed = 4
} } } }
_DATA = {
  Save = {
    ActiveTeam = { Bank = 10000, Money = 0 },
    Rand = { Next = function(_, total) return total - 1 end }
  }
}
GAME = {
  AddToPlayerMoney = function(_, amount)
    event_log[#event_log + 1] = 'reward'
    _DATA.Save.ActiveTeam.Money = _DATA.Save.ActiveTeam.Money + amount
  end
}

local State = require 'echoes_of_the_abyss.state'
local Construction = require 'echoes_of_the_abyss.construction'
local Attempt = require 'echoes_of_the_abyss.attempt'

local target0, earned0, kept0 = Attempt.ScaleReserveTotals(1000, 1123, 0)
local target20, _, kept20 = Attempt.ScaleReserveTotals(1000, 1123, 20)
local target50, _, kept50 = Attempt.ScaleReserveTotals(1000, 1123, 50)
local target100, _, kept100 = Attempt.ScaleReserveTotals(1000, 1123, 100)
assert(target0 == 1000 and earned0 == 123 and kept0 == 0)
assert(target20 == 1024 and kept20 == 24)
assert(target50 == 1061 and kept50 == 61)
assert(target100 == 1123 and kept100 == 123)

local ok, meta = State.MigrateMeta(nil)
assert(ok)
SV = { EOTA = { Meta = meta } }

meta.ExpansionTokens = 1
meta.FacilityLevels.Combee = 2
local queued, first_job = Construction.QueueUpgrade(meta, 'Kecleon')
assert(queued and first_job.Sequence == 1 and meta.ExpansionTokens == 0)

Attempt.Start('eota_bramble_woods')
assert(SV.EOTA.Attempt.ReserveEXP.Percent == 0 and
  SV.EOTA.Attempt.ReserveEXP.Applied == false and
  #SV.EOTA.Attempt.ReserveEXP.Members == 0)
SV.EOTA.Attempt.FloorsCleared = 2
SV.EOTA.Attempt.Outcome = 'victory'
local settled, interest, result = Attempt.Reconcile()
assert(settled and interest == 0 and result.Victory.TokenAwarded and
  result.Construction.Completed and meta.TotalVictories == 1 and
  meta.ExpansionTokens == 1 and meta.FacilityLevels.Kecleon == 2 and
  meta.TownDevelopmentPoints == 1 and result.Garden.ReadyHarvests == 0 and
  result.Garden.FloorProgress == 2 and SV.EOTA.Attempt == nil)
local last_sequence = meta.LastSettledAttemptSequence
local again = Attempt.Reconcile()
assert(again == false and meta.TotalVictories == 1 and
  meta.LastSettledAttemptSequence == last_sequence)

local acknowledged = Construction.AcknowledgeReveal(meta, first_job.Sequence)
assert(acknowledged)
local second_queued = Construction.QueueUpgrade(meta, 'Xatu')
assert(second_queued and meta.ExpansionTokens == 0)
Attempt.Start('eota_bramble_woods')
assert(SV.EOTA.Attempt.FirstClearEligible == false)
SV.EOTA.Attempt.FloorsCleared = 1
SV.EOTA.Attempt.Outcome = 'victory'
local repeat_settled, _, repeat_result = Attempt.Reconcile()
assert(repeat_settled and not repeat_result.Victory.TokenAwarded and
  repeat_result.Construction.Completed and meta.TotalVictories == 2 and
  meta.ExpansionTokens == 0 and meta.FacilityLevels.Xatu == 2 and
  #meta.RewardedDungeons == 1 and repeat_result.Garden.FloorProgress == 3)

Construction.AcknowledgeReveal(meta)
meta.ExpansionTokens = 1
assert(Construction.QueueUpgrade(meta, 'Storage'))
Attempt.Start('eota_bramble_woods')
SV.EOTA.Attempt.FloorsCleared = 3
SV.EOTA.Attempt.Outcome = 'death'
meta.Missions.Jobs = {{
  Id = 1, Revision = 1, Class = 'normal', Objective = 'rescue',
  ZoneId = 'eota_bramble_woods', Segment = 0, Floor = 2,
  Client = 'pidgey', Target = 'caterpie', Difficulty = 1,
  RescuePoints = 15,
  Reward = { Money = 125, ItemId = nil, Amount = 0 },
  Status = 'completed'
}}
meta.Missions.NextJobId = 2
local lost, death_interest, death_result = Attempt.Reconcile()
assert(lost and death_interest == 0 and death_result.Victory == nil and
  death_result.FirstDefeatHelp == true and _DATA.Save.ActiveTeam.Money == 625 and
  meta.FirstDefeatHelpClaimed == true and meta.FirstDefeatHelpPending == true and
  death_result.Construction.Completed and #meta.Construction.Queue == 0 and
  meta.FacilityLevels.Storage == 1 and meta.TotalVictories == 2 and
  meta.TownDevelopmentPoints == 3 and #death_result.Garden.Generated == 1 and
  death_result.Garden.ReadyHarvests == 1 and
  meta.Garden.ReadyHarvests[1] == 'berry_rawst' and
  salvage_calls == 1 and event_log[#event_log - 1] == 'salvage' and
  event_log[#event_log] == 'reward' and
  #meta.PendingRewardReports == 1 and
  #meta.Missions.Jobs == 0 and meta.Missions.RescuePoints == 15)

assert(State.ValidateMeta(meta))

local growth = { EXPTable = {
  [0] = 0, [1] = 100, [2] = 300, [3] = 600, [4] = 1000
} }
local reserve_member = {
  BaseForm = { Species = 'audino_test', Form = 0, Skin = 'normal', Gender = 'Unknown' },
  Nickname = '', OriginalUUID = 'reserve-a', OriginalTeam = 'eota',
  Discriminator = 101, Level = 1, EXP = 50
}
local new_member = {
  BaseForm = { Species = 'new_test', Form = 0, Skin = 'normal', Gender = 'Unknown' },
  Nickname = '', OriginalUUID = 'reserve-new', OriginalTeam = 'eota',
  Discriminator = 102, Level = 1, EXP = 25
}
_DATA.Start = { MaxLevel = 5 }
_DATA.GetMonster = function(_, _) return { EXPTable = 'test_growth' } end
_DATA.GetGrowth = function(_, _) return growth end
_DATA.Save.ActiveTeam.Assembly = { Count = 1, [0] = reserve_member }
meta.FacilityLevels.Audino = 2
Attempt.Start('eota_bramble_woods')
assert(#SV.EOTA.Attempt.ReserveEXP.Members == 1 and
  SV.EOTA.Attempt.ReserveEXP.Percent == 50)
reserve_member.Level = 3
reserve_member.EXP = 50
-- A newly inserted/reordered reserve must not crash settlement or inherit a
-- percentage from an expedition it did not start.
_DATA.Save.ActiveTeam.Assembly = {
  Count = 2, [0] = new_member, [1] = reserve_member
}
local outcome = Attempt.Finish(
  RogueEssence.Data.GameProgress.ResultType.GaveUp)
-- Finish executes while native challenge backups can still be active.  The
-- reserve share must wait for hub reconciliation after EndDungeonRun.
assert(outcome == 'abandon' and reserve_member.Level == 3 and
  reserve_member.EXP == 50 and new_member.Level == 1 and new_member.EXP == 25)
local repeated = Attempt.Finish(
  RogueEssence.Data.GameProgress.ResultType.GaveUp)
assert(repeated == 'abandon' and reserve_member.Level == 3 and
  reserve_member.EXP == 50)
local reserve_settled, _, reserve_result = Attempt.Reconcile()
assert(reserve_settled and reserve_result.FirstDefeatHelp == false and
  _DATA.Save.ActiveTeam.Money == 625 and reserve_member.Level == 2 and
  reserve_member.EXP == 100 and new_member.Level == 1 and new_member.EXP == 25)
assert(salvage_calls == 2)

local Missions = require 'echoes_of_the_abyss.missions'
meta.Missions.Jobs = {{
  Id = 2, Revision = 2, Class = 'normal', Objective = 'rescue',
  ZoneId = 'eota_bramble_woods', Segment = 0, Floor = 3,
  Client = 'cubone', Target = 'eevee', Difficulty = 1,
  RescuePoints = 20,
  Reward = { Money = 200, ItemId = nil, Amount = 0 },
  Status = 'accepted'
}}
meta.Missions.NextJobId = 3
_DATA.Save.ActiveTeam.Assembly = { Count = 0 }
local victories_before_return = meta.TotalVictories
Attempt.Start('eota_bramble_woods')
assert(Missions.MarkCompleted(2))
assert(Attempt.RequestMissionReturn())
local mission_outcome = Attempt.Finish(
  RogueEssence.Data.GameProgress.ResultType.Escaped)
assert(mission_outcome == 'mission_return' and
  SV.EOTA.Attempt.ExitKind == 'mission_return')
local mission_settled, _, mission_result = Attempt.Reconcile()
assert(mission_settled and mission_result.Victory == nil and
  salvage_calls == 2 and meta.TotalVictories == victories_before_return and
  #meta.Missions.Jobs == 0 and #meta.PendingRewardReports == 2 and
  meta.PendingRewardReports[2].AttemptSequence ==
    meta.LastSettledAttemptSequence and
  _DATA.Save.ActiveTeam.Money == 825)

-- Stable identity keeps same-species, same-name reserves attached to their
-- own expedition snapshot after a roster reorder.
local twin_a = {
  BaseForm = { Species = 'twin_test', Form = 0, Skin = 'normal', Gender = 'Unknown' },
  Nickname = '', OriginalUUID = 'twin-a', OriginalTeam = 'eota',
  Discriminator = 201, Level = 1, EXP = 0
}
local twin_b = {
  BaseForm = { Species = 'twin_test', Form = 0, Skin = 'normal', Gender = 'Unknown' },
  Nickname = '', OriginalUUID = 'twin-b', OriginalTeam = 'eota',
  Discriminator = 202, Level = 1, EXP = 0
}
_DATA.Save.ActiveTeam.Assembly = { Count = 2, [0] = twin_a, [1] = twin_b }
Attempt.Start('eota_bramble_woods')
_DATA.Save.ActiveTeam.Assembly = { Count = 2, [0] = twin_b, [1] = twin_a }
local twin_matches = Attempt.FindReserveMembers(_DATA.Save.ActiveTeam)
assert(#twin_matches == 2 and twin_matches[1].Member == twin_a and
  twin_matches[2].Member == twin_b)
SV.EOTA.Attempt = nil

_DATA.Save.ActiveTeam.Assembly = { Count = 0 }
Attempt.Start('eota_bramble_woods')
assert(Attempt.CaptureSideReturn(
  'eota_bramble_woods', 1, 0, 6, 0))
local side_return = Attempt.GetSideReturn('eota_bramble_woods', 1)
assert(side_return ~= nil and side_return.ParentSegment == 0 and
  side_return.Map == 6 and
  Attempt.ConfirmSideReturn('eota_bramble_woods', 0, 6) and
  Attempt.GetSideReturn('eota_bramble_woods', 1) == nil)
SV.EOTA.Attempt = nil

Attempt.Start('eota_bramble_woods')
assert(Attempt.CaptureSideReturn(
  'eota_bramble_woods', 1, 0, 6, 0))
Attempt.Finish(RogueEssence.Data.GameProgress.ResultType.GaveUp)
assert(SV.EOTA.Attempt.SideReturn == nil)
SV.EOTA.Attempt = nil

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":10,"kind":"attempt-construction-v8",' ..
  '"passed":true,"cases":15}'
