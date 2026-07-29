local Campaign = require 'echoes_of_the_abyss.campaign'
local State = require 'echoes_of_the_abyss.state'
local StoryState = require 'echoes_of_the_abyss.story_state'
local IntroState = require 'echoes_of_the_abyss.intro_state'

local Export = {}
Export.SCHEMA_VERSION = 9

local ESCAPES = {
  ['"'] = '\\"', ['\\'] = '\\\\', ['\b'] = '\\b', ['\f'] = '\\f',
  ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t'
}

local function json_string(value)
  local escaped = string.gsub(tostring(value), '[%z\1-\31\\"]', function(character)
    return ESCAPES[character] or string.format('\\u%04X', string.byte(character))
  end)
  return '"' .. escaped .. '"'
end

local function json_list(values)
  local encoded = {}
  for index = 1, #values do encoded[index] = json_string(values[index]) end
  return '[' .. table.concat(encoded, ',') .. ']'
end

local function sorted_keys(values)
  local keys = {}
  for key in pairs(values) do keys[#keys + 1] = key end
  table.sort(keys)
  return keys
end

local function json_map(values)
  local keys = sorted_keys(values)
  local encoded = {}
  for index = 1, #keys do
    local key = keys[index]
    encoded[index] = json_string(key) .. ':' .. tostring(values[key])
  end
  return '{' .. table.concat(encoded, ',') .. '}'
end

local function json_recruitment_result(result)
  return '{"pullNumber":' .. tostring(result.PullNumber) ..
    ',"species":' .. json_string(result.Species) ..
    ',"rarity":' .. json_string(result.Rarity) ..
    ',"duplicate":' .. tostring(result.Duplicate) ..
    ',"refundAmount":' .. tostring(result.RefundAmount) ..
    ',"legacyExpansionTokensAwarded":' ..
      tostring(result.LegacyExpansionTokensAwarded) ..
    ',"guaranteeApplied":' .. tostring(result.GuaranteeApplied) ..
    ',"price":' .. tostring(result.Price) .. '}'
end

local function json_pending_reveal(pending)
  if pending == nil then return 'null' end
  local results = {}
  for index = 1, #pending.Results do
    results[index] = json_recruitment_result(pending.Results[index])
  end
  return '{"firstPullNumber":' .. tostring(pending.FirstPullNumber) ..
    ',"results":[' .. table.concat(results, ',') .. ']' ..
    ',"nextRevealIndex":' .. tostring(pending.NextRevealIndex) ..
    ',"grossPrice":' .. tostring(pending.GrossPrice) ..
    ',"totalRefund":' .. tostring(pending.TotalRefund) .. '}'
end

local function json_construction_job(job)
  if job == nil then return 'null' end
  return '{"sequence":' .. tostring(job.Sequence) ..
    ',"facilityId":' .. json_string(job.FacilityId) ..
    ',"fromLevel":' .. tostring(job.FromLevel) ..
    ',"toLevel":' .. tostring(job.ToLevel) .. '}'
end

local function json_construction(envelope)
  local queue = {}
  for index = 1, #envelope.Queue do
    queue[index] = json_construction_job(envelope.Queue[index])
  end
  return '{"nextSequence":' .. tostring(envelope.NextSequence) ..
    ',"queue":[' .. table.concat(queue, ',') .. ']' ..
    ',"pendingReveal":' .. json_construction_job(envelope.PendingReveal) .. '}'
end

local function json_stock(stock)
  local values = {}
  for index = 1, #stock do
    local entry = stock[index]
    values[index] = '{"itemId":' .. json_string(entry.ItemId) ..
      ',"amount":' .. tostring(entry.Amount) ..
      ',"price":' .. tostring(entry.Price) .. '}'
  end
  return '[' .. table.concat(values, ',') .. ']'
end

local function json_campaign()
  local values = {}
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    values[index] = '{"id":' .. json_string(entry.Id) ..
      ',"level":' .. tostring(entry.Level) ..
      ',"unlock":' .. json_string(Campaign.UnlockState(entry.Id)) .. '}'
  end
  return '[' .. table.concat(values, ',') .. ']'
end

local function json_missions(missions)
  local jobs = {}
  for index = 1, #missions.Jobs do
    local job = missions.Jobs[index]
    jobs[index] = '{"id":' .. tostring(job.Id) ..
      ',"revision":' .. tostring(job.Revision) ..
      ',"class":' .. json_string(job.Class) ..
      ',"zoneId":' .. json_string(job.ZoneId) ..
      ',"segment":' .. tostring(job.Segment) ..
      ',"floor":' .. tostring(job.Floor) ..
      ',"target":' .. json_string(job.Target) ..
      ',"status":' .. json_string(job.Status) .. '}'
  end
  return '{"rescuePoints":' .. tostring(missions.RescuePoints) ..
    ',"nextJobId":' .. tostring(missions.NextJobId) ..
    ',"boardRevision":' .. tostring(missions.BoardRevision) ..
    ',"boardSeed":' .. tostring(missions.BoardSeed) ..
    ',"lastRefreshAttemptSequence":' ..
      tostring(missions.LastRefreshAttemptSequence) ..
    ',"jobs":[' .. table.concat(jobs, ',') .. ']}'
end

function Export.State()
  local ok, err = State.Ensure()
  assert(ok, err)
  local meta = SV.EOTA.Meta
  local attempt = SV.EOTA.Attempt
  local story = StoryState.Snapshot()
  local intro = IntroState.Snapshot()
  local attempt_json = 'null'
  if attempt ~= nil then
    attempt_json = '{"sequence":' .. tostring(attempt.Sequence) ..
      ',"bankAtStart":' .. tostring(attempt.BankAtStart) ..
      ',"floorsCleared":' .. tostring(attempt.FloorsCleared) ..
      ',"dungeonId":' .. json_string(attempt.DungeonId) ..
      ',"firstClearEligible":' .. tostring(attempt.FirstClearEligible) ..
      ',"legacyVictoryApplied":' .. tostring(attempt.LegacyVictoryApplied) ..
      ',"exitKind":' ..
        (attempt.ExitKind and json_string(attempt.ExitKind) or 'null') ..
      ',"sideReturn":' .. (attempt.SideReturn ~= nil and
        ('{"zoneId":' .. json_string(attempt.SideReturn.ZoneId) ..
          ',"sideSegment":' .. tostring(attempt.SideReturn.SideSegment) ..
          ',"parentSegment":' .. tostring(attempt.SideReturn.ParentSegment) ..
          ',"map":' .. tostring(attempt.SideReturn.Map) ..
          ',"entry":' .. tostring(attempt.SideReturn.Entry) .. '}') or 'null') ..
      ',"outcome":' .. (attempt.Outcome and json_string(attempt.Outcome) or 'null') .. '}'
  end
  return '{"schemaVersion":10,"meta":{' ..
    '"introCompleted":' .. tostring(meta.IntroCompleted) .. ',' ..
    '"onboardingVersion":' .. tostring(meta.OnboardingVersion) .. ',' ..
    '"starterSelectionCompleted":' ..
      tostring(meta.StarterSelectionCompleted) .. ',' ..
    '"townDevelopmentPoints":' ..
      tostring(meta.TownDevelopmentPoints) .. ',' ..
    '"abyssSigilUnlocked":' .. tostring(meta.AbyssSigilUnlocked) .. ',' ..
    '"totalVictories":' .. tostring(meta.TotalVictories) .. ',' ..
    '"expansionTokens":' .. tostring(meta.ExpansionTokens) .. ',' ..
    '"purchasedExpansionTokens":' ..
      tostring(meta.PurchasedExpansionTokens) .. ',' ..
    '"rewardedDungeons":' .. json_list(meta.RewardedDungeons) .. ',' ..
    '"firstDefeatHelpClaimed":' ..
      tostring(meta.FirstDefeatHelpClaimed == true) .. ',' ..
    '"firstDefeatHelpPending":' ..
      tostring(meta.FirstDefeatHelpPending == true) .. ',' ..
    '"salvageFavorites":' .. json_list(meta.SalvageFavorites or {}) .. ',' ..
    '"encounteredBosses":' .. json_map(meta.EncounteredBosses or {}) .. ',' ..
    '"facilityLevels":' .. json_map(meta.FacilityLevels) .. ',' ..
    '"construction":' .. json_construction(meta.Construction) .. ',' ..
    '"missions":' .. json_missions(meta.Missions) .. ',' ..
    '"preferences":{"missionRewardStyle":' ..
      json_string(meta.Preferences.MissionRewardStyle) ..
      ',"missionPostCompletion":' ..
      json_string(meta.Preferences.MissionPostCompletion) ..
      ',"missionThanks":' ..
      tostring(meta.Preferences.MissionThanks == true) .. '},' ..
    '"pendingRewardReportCount":' ..
      tostring(#meta.PendingRewardReports) .. ',' ..
    '"garden":{"floorProgress":' .. tostring(meta.Garden.FloorProgress) ..
      ',"readyHarvests":' .. json_list(meta.Garden.ReadyHarvests) .. '},' ..
    '"unlockedSpecies":' .. json_list(meta.UnlockedSpecies) .. ',' ..
    '"defeatAffinity":' .. json_map(meta.DefeatAffinity) .. ',' ..
    '"recruitment":{"totalPulls":' ..
      tostring(meta.Recruitment.TotalPulls) ..
      ',"consecutiveDuplicates":' ..
      tostring(meta.Recruitment.ConsecutiveDuplicates) ..
      ',"pendingReveal":' ..
      json_pending_reveal(meta.Recruitment.PendingReveal) .. '},' ..
    '"shop":{"refreshCount":' .. tostring(meta.Shop.RefreshCount) ..
      ',"stock":' .. json_stock(meta.Shop.Stock) .. '}' ..
    '},"intro":{"schemaVersion":' .. tostring(intro.SchemaVersion) ..
      ',"introSeen":' .. tostring(intro.intro_seen) ..
      ',"introSkipped":' .. tostring(intro.intro_skipped) ..
      ',"sceneS0":' .. tostring(intro.scene_s0) ..
      ',"sceneS1b":' .. tostring(intro.scene_s1b) ..
      ',"celebiStage":' .. tostring(intro.celebi_stage) ..
      ',"arrivalMotionSignature":' ..
        json_string(intro.arrival_motion_signature) ..
      ',"flowPhase":' .. json_string(intro.flow_phase) .. '}' ..
    ',"story":{"schemaVersion":' .. tostring(story.SchemaVersion) ..
      ',"seen":' .. json_map(story.Seen) ..
      ',"celebiStage":' .. tostring(story.CelebiStage) ..
      ',"campaignPhase":' .. tostring(story.CampaignPhase) .. '}' ..
    ',"attempt":' .. attempt_json .. ',"campaign":' .. json_campaign() ..
    ',"legacyRunEnvelope":false}'
end

return Export
