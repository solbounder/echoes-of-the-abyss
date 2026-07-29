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
_DATA = {
  Save = {
    ActiveTeam = { Bank = 10000 },
    Rand = { Next = function(_, total) return total - 1 end }
  }
}

local State = require 'echoes_of_the_abyss.state'
local Construction = require 'echoes_of_the_abyss.construction'
local Attempt = require 'echoes_of_the_abyss.attempt'

local ok, meta = State.MigrateMeta(nil)
assert(ok)
SV = { EOTA = { Meta = meta } }

meta.ExpansionTokens = 1
meta.FacilityLevels.Combee = 2
local queued, first_job = Construction.QueueUpgrade(meta, 'Kecleon')
assert(queued and first_job.Sequence == 1 and meta.ExpansionTokens == 0)

Attempt.Start('eota_bramble_woods')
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
  death_result.Construction.Completed and #meta.Construction.Queue == 0 and
  meta.FacilityLevels.Storage == 1 and meta.TotalVictories == 2 and
  meta.TownDevelopmentPoints == 3 and #death_result.Garden.Generated == 1 and
  death_result.Garden.ReadyHarvests == 1 and
  meta.Garden.ReadyHarvests[1] == 'berry_rawst')

assert(State.ValidateMeta(meta))
EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":5,"kind":"attempt-construction-v5",' ..
  '"passed":true,"cases":3}'
