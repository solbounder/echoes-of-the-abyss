local State = require 'echoes_of_the_abyss.state'

local cases = 0

local function copy(value)
  if type(value) ~= 'table' then return value end
  local result = {}
  for key, child in pairs(value) do result[copy(key)] = copy(child) end
  return result
end

local function v6()
  local ok, meta = State.MigrateMeta(nil)
  assert(ok)
  meta.SchemaVersion = 6
  meta.Missions = nil
  meta.Preferences = nil
  meta.PendingRewardReports = nil
  return meta
end

local function v7()
  local ok, meta = State.MigrateMeta(nil)
  assert(ok)
  meta.SchemaVersion = 7
  meta.Preferences = nil
  meta.PendingRewardReports = nil
  return meta
end

local function job(id, status)
  return {
    Id = id, Revision = 1, Class = 'normal', Objective = 'rescue',
    ZoneId = 'eota_bramble_woods', Segment = 0, Floor = id + 1,
    Client = 'pidgey', Target = 'caterpie', Difficulty = 1,
    RescuePoints = 20,
    Reward = { Money = 500, ItemId = 'berry_oran', Amount = 1 },
    Status = status
  }
end

local fresh_ok, fresh = State.MigrateMeta(nil)
assert(fresh_ok and fresh.SchemaVersion == 11 and
  fresh.SpecialSkillsMigration.Version == 1 and
  fresh.SpecialSkillsMigration.State == 'done' and
  fresh.FacilityLevels.Noctowl == 0 and fresh.ExpansionTokens == 0 and
  fresh.Missions.RescuePoints == 0 and fresh.Missions.NextJobId == 1 and
  #fresh.Missions.Jobs == 0 and
  fresh.Preferences.MissionRewardStyle == 'original' and
  fresh.Preferences.MissionPostCompletion == 'ask' and
  fresh.Preferences.MissionThanks == true and
  #fresh.PendingRewardReports == 0 and State.ValidateMeta(fresh))
cases = cases + 1

local unbuilt = v6()
local ok, migrated, changed, err, effects = State.MigrateMeta(unbuilt)
assert(ok and changed and err == nil and migrated.SchemaVersion == 11 and
  migrated.SpecialSkillsMigration.State == 'pending' and
  migrated.FacilityLevels.Noctowl == 0 and
  not effects.LegacyNoctowlArchivePreserved and State.ValidateMeta(migrated))
cases = cases + 1

local built = v6()
built.FacilityLevels.Noctowl = 1
ok, migrated, changed, err, effects = State.MigrateMeta(built)
assert(ok and changed and migrated.FacilityLevels.Noctowl == 2 and
  effects.LegacyNoctowlArchivePreserved and State.ValidateMeta(migrated))
local again_ok, again, again_changed = State.MigrateMeta(migrated)
assert(again_ok and again == migrated and not again_changed)
cases = cases + 1

local pending = v6()
pending.FacilityLevels.Noctowl = 1
pending.Construction.NextSequence = 2
pending.Construction.PendingReveal = {
  Sequence = 1, FacilityId = 'Noctowl', FromLevel = 0, ToLevel = 1
}
ok, migrated = State.MigrateMeta(pending)
assert(ok and migrated.FacilityLevels.Noctowl == 2 and
  migrated.Construction.PendingReveal.FromLevel == 1 and
  migrated.Construction.PendingReveal.ToLevel == 2 and
  State.ValidateMeta(migrated))
cases = cases + 1

local queued = v6()
queued.ExpansionTokens = 0
queued.Construction.NextSequence = 2
queued.Construction.Queue = {
  { Sequence = 1, FacilityId = 'Noctowl', FromLevel = 0, ToLevel = 1 }
}
local before = copy(queued.Construction.Queue[1])
ok, migrated = State.MigrateMeta(queued)
assert(ok and migrated.FacilityLevels.Noctowl == 0 and
  migrated.Construction.Queue[1].FromLevel == before.FromLevel and
  migrated.Construction.Queue[1].ToLevel == before.ToLevel and
  State.ValidateMeta(migrated))
cases = cases + 1

local jobs = v7()
jobs.Missions.Jobs = {
  job(1, 'offered'), job(2, 'accepted'), job(3, 'completed')
}
jobs.Missions.NextJobId = 4
ok, migrated = State.MigrateMeta(jobs)
assert(ok and migrated.SchemaVersion == 11 and
  #migrated.Missions.Jobs == 3 and
  migrated.Missions.Jobs[1].Status == 'offered' and
  migrated.Missions.Jobs[2].Status == 'accepted' and
  migrated.Missions.Jobs[3].Status == 'completed' and
  migrated.Preferences.MissionRewardStyle == 'original' and
  migrated.Preferences.MissionPostCompletion == 'ask' and
  migrated.Preferences.MissionThanks == true and
  #migrated.PendingRewardReports == 0 and State.ValidateMeta(migrated))
cases = cases + 1

local compact = copy(migrated)
compact.Preferences.MissionRewardStyle = 'compact'
assert(State.ValidateMeta(compact))
compact.Preferences.MissionRewardStyle = 'verbose'
assert(not State.ValidateMeta(compact))
compact.Preferences.MissionRewardStyle = 'original'
compact.Preferences.MissionPostCompletion = 'invalid'
assert(not State.ValidateMeta(compact))
compact.Preferences.MissionPostCompletion = 'continue'
compact.Preferences.MissionThanks = 'yes'
assert(not State.ValidateMeta(compact))
cases = cases + 1

local report_meta = copy(migrated)
local completed = copy(report_meta.Missions.Jobs[3])
report_meta.Missions.Jobs = {
  report_meta.Missions.Jobs[1], report_meta.Missions.Jobs[2]
}
report_meta.PendingRewardReports = {{
  JobId = completed.Id,
  AttemptSequence = 8,
  Job = completed,
  Delivery = 'storage',
  Sold = 0,
  RescuePointsBefore = 90,
  RescuePointsAfter = 110,
  RankBefore = 'bronze',
  RankAfter = 'silver'
}}
assert(State.ValidateMeta(report_meta))
report_meta.PendingRewardReports[2] =
  copy(report_meta.PendingRewardReports[1])
assert(not State.ValidateMeta(report_meta))
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":11,' ..
  '"kind":"missions-schema-v10",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
