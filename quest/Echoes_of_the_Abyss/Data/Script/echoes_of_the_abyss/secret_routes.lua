local Campaign = require 'echoes_of_the_abyss.campaign'
local Recovery = require 'echoes_of_the_abyss.recovery'
local State = require 'echoes_of_the_abyss.state'

local SecretRoutes = {}

function SecretRoutes.IsEligible(entry)
  assert(entry ~= nil and entry.RouteKind == 'secret',
    'secret route eligibility requires a secret entry')
  local predecessor = Campaign.DUNGEONS[entry.UnlockAfter]
  assert(predecessor ~= nil, 'secret route prerequisite is invalid')
  return Campaign.IsCompleted(predecessor.Id)
end

function SecretRoutes.AvailableEntries()
  local entries = {}
  for index = 1, #Campaign.SECRET_DUNGEONS do
    local entry = Campaign.SECRET_DUNGEONS[index]
    if Campaign.IsUnlocked(entry.Id) or SecretRoutes.IsEligible(entry) then
      entries[#entries + 1] = entry
    end
  end
  return entries
end

function SecretRoutes.Buy(id)
  local ok, err = State.Ensure()
  assert(ok, err)
  local entry = Campaign.Get(id)
  assert(entry ~= nil and entry.RouteKind == 'secret',
    'unknown secret route ' .. tostring(id))
  if Campaign.IsUnlocked(id) then return false, 'already_unlocked', entry end
  if not SecretRoutes.IsEligible(entry) then
    return false, 'prerequisite_locked', entry
  end
  local money = tonumber(GAME:GetPlayerMoney())
  if money < entry.Price then
    return false, 'insufficient_funds', entry
  end

  Recovery.BackupMainSave('unlock_secret_route_' .. id)
  GAME:RemoveFromPlayerMoney(entry.Price)
  GAME:UnlockDungeon(id)
  assert(Campaign.IsUnlocked(id),
    'native secret route unlock did not commit: ' .. id)
  GAME:GroundSave()
  PrintInfo('[EOTA] secret_route_unlocked dungeon=' .. id ..
    ' price=' .. tostring(entry.Price) .. ' wallet_before=' .. tostring(money) ..
    ' prerequisite=' .. Campaign.DUNGEONS[entry.UnlockAfter].Id)
  return true, 'purchased', entry
end

return SecretRoutes
