local MissionPreferences = {}

local POST_VALUES = { 'ask', 'return', 'continue' }
local REWARD_VALUES = { 'original', 'compact' }

local function valid_choice(choice, count)
  return type(choice) == 'number' and choice == math.floor(choice) and
    choice >= 1 and choice <= count
end

local function index_of(values, value)
  for index, candidate in ipairs(values) do
    if candidate == value then return index end
  end
  return 1
end

function MissionPreferences.PostIndex(value)
  return index_of(POST_VALUES, value)
end

function MissionPreferences.ThanksIndex(value)
  return value == true and 1 or 2
end

function MissionPreferences.RewardIndex(value)
  return index_of(REWARD_VALUES, value)
end

function MissionPreferences.ApplyPost(preferences, choice)
  if type(preferences) ~= 'table' or not valid_choice(choice, #POST_VALUES) then return false end
  local value = POST_VALUES[choice]
  if preferences.MissionPostCompletion == value then return false end
  preferences.MissionPostCompletion = value
  return true
end

function MissionPreferences.ApplyThanks(preferences, choice)
  if type(preferences) ~= 'table' or not valid_choice(choice, 2) then return false end
  local value = choice == 1
  if preferences.MissionThanks == value then return false end
  preferences.MissionThanks = value
  return true
end

function MissionPreferences.ApplyReward(preferences, choice)
  if type(preferences) ~= 'table' or not valid_choice(choice, #REWARD_VALUES) then return false end
  local value = REWARD_VALUES[choice]
  if preferences.MissionRewardStyle == value then return false end
  preferences.MissionRewardStyle = value
  return true
end

return MissionPreferences
