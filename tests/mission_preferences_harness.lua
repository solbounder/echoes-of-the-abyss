local Preferences = require 'echoes_of_the_abyss.mission_preferences'
local cases = 0
local preferences = { MissionPostCompletion = 'ask', MissionThanks = true, MissionRewardStyle = 'original' }

assert(Preferences.PostIndex('ask') == 1 and Preferences.PostIndex('return') == 2 and
  Preferences.PostIndex('continue') == 3 and Preferences.PostIndex('invalid') == 1)
assert(Preferences.ThanksIndex(true) == 1 and Preferences.ThanksIndex(false) == 2)
assert(Preferences.RewardIndex('original') == 1 and Preferences.RewardIndex('compact') == 2 and
  Preferences.RewardIndex('invalid') == 1)
cases = cases + 1

assert(Preferences.ApplyPost(preferences, 2) and preferences.MissionPostCompletion == 'return')
assert(Preferences.ApplyThanks(preferences, 2) and preferences.MissionThanks == false)
assert(Preferences.ApplyReward(preferences, 2) and preferences.MissionRewardStyle == 'compact')
cases = cases + 1

assert(not Preferences.ApplyPost(preferences, 2) and not Preferences.ApplyThanks(preferences, 2) and
  not Preferences.ApplyReward(preferences, 2))
cases = cases + 1

local before_post, before_thanks, before_reward = preferences.MissionPostCompletion,
  preferences.MissionThanks, preferences.MissionRewardStyle
for _, choice in ipairs({ 0, 3, -1 }) do
  assert(not Preferences.ApplyThanks(preferences, choice) and not Preferences.ApplyReward(preferences, choice))
end
assert(not Preferences.ApplyPost(preferences, 4))
assert(preferences.MissionPostCompletion == before_post and preferences.MissionThanks == before_thanks and
  preferences.MissionRewardStyle == before_reward)
cases = cases + 1

assert(not Preferences.ApplyPost(preferences, nil) and not Preferences.ApplyThanks(preferences, nil) and
  not Preferences.ApplyReward(preferences, nil))
assert(not Preferences.ApplyPost(preferences, -1) and not Preferences.ApplyThanks(preferences, -1) and
  not Preferences.ApplyReward(preferences, -1))
assert(preferences.MissionPostCompletion == before_post and preferences.MissionThanks == before_thanks and
  preferences.MissionRewardStyle == before_reward)
cases = cases + 1

assert(not Preferences.ApplyPost(nil, 1) and not Preferences.ApplyThanks(nil, 1) and
  not Preferences.ApplyReward(nil, 1))
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":1,"kind":"mission-preferences-v1","passed":true,"cases":' .. tostring(cases) .. '}'
