package.loaded['echoes_of_the_abyss.recovery'] = {
  BackupMainSave = function() return true end
}
package.loaded['echoes_of_the_abyss.salvage'] = {
  Apply = function()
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
local lost, death_interest, death_result = Attempt.Reconcile()
assert(lost and death_interest == 0 and death_result.Victory == nil and
  death_result.FirstDefeatHelp == true and _DATA.Save.ActiveTeam.Money == 500 and
  meta.FirstDefeatHelpClaimed == true and meta.FirstDefeatHelpPending == true and
  death_result.Construction.Completed and #meta.Construction.Queue == 0 and
  meta.FacilityLevels.Storage == 1 and meta.TotalVictories == 2 and
  meta.TownDevelopmentPoints == 3 and #death_result.Garden.Generated == 1 and
  death_result.Garden.ReadyHarvests == 1 and
  meta.Garden.ReadyHarvests[1] == 'berry_rawst')

assert(State.ValidateMeta(meta))

local growth = { EXPTable = {
  [0] = 0, [1] = 100, [2] = 300, [3] = 600, [4] = 1000
} }
local reserve_member = {
  BaseForm = { Species = 'audino_test', Form = 0, Skin = 'normal', Gender = 'Unknown' },
  Nickname = '', Level = 1, EXP = 50
}
local new_member = {
  BaseForm = { Species = 'new_test', Form = 0, Skin = 'normal', Gender = 'Unknown' },
  Nickname = '', Level = 1, EXP = 25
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
  _DATA.Save.ActiveTeam.Money == 500 and reserve_member.Level == 2 and
  reserve_member.EXP == 100 and new_member.Level == 1 and new_member.EXP == 25)

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":6,"kind":"attempt-construction-v6",' ..
  '"passed":true,"cases":10}'
