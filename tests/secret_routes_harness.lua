local Catalog = require 'echoes_of_the_abyss.generated.abyss_catalog'
local unlocks = {}
local completed = {}
local wallet = 0
local backups = 0
local saves = 0

local Campaign = {
  DUNGEONS = Catalog.DUNGEONS,
  SECRET_DUNGEONS = Catalog.SECRET_DUNGEONS
}
function Campaign.Get(id)
  for _, entry in ipairs(Campaign.DUNGEONS) do if entry.Id == id then return entry end end
  for _, entry in ipairs(Campaign.SECRET_DUNGEONS) do if entry.Id == id then return entry end end
end
function Campaign.IsUnlocked(id) return unlocks[id] == true or completed[id] == true end
function Campaign.IsCompleted(id) return completed[id] == true end

package.loaded['echoes_of_the_abyss.campaign'] = Campaign
package.loaded['echoes_of_the_abyss.recovery'] = {
  BackupMainSave = function() backups = backups + 1 end
}
package.loaded['echoes_of_the_abyss.state'] = {
  Ensure = function() return true end
}

GAME = {
  GetPlayerMoney = function() return wallet end,
  RemoveFromPlayerMoney = function(_, price) wallet = wallet - price end,
  UnlockDungeon = function(_, id) unlocks[id] = true end,
  GroundSave = function() saves = saves + 1 end
}
PrintInfo = function() end

local SecretRoutes = require 'echoes_of_the_abyss.secret_routes'
assert(#Catalog.DUNGEONS == 13 and #Catalog.SECRET_DUNGEONS == 6)
assert(#SecretRoutes.AvailableEntries() == 0)

completed[Catalog.DUNGEONS[3].Id] = true
local available = SecretRoutes.AvailableEntries()
assert(#available == 1 and available[1].Id == 'eota_tiny_tunnel')

wallet = 4999
local bought, reason = SecretRoutes.Buy('eota_tiny_tunnel')
assert(not bought and reason == 'insufficient_funds' and wallet == 4999 and
  backups == 0 and saves == 0 and not unlocks.eota_tiny_tunnel)

wallet = 5000
bought, reason = SecretRoutes.Buy('eota_tiny_tunnel')
assert(bought and reason == 'purchased' and wallet == 0 and backups == 1 and
  saves == 1 and unlocks.eota_tiny_tunnel)

wallet = 10000
bought, reason = SecretRoutes.Buy('eota_tiny_tunnel')
assert(not bought and reason == 'already_unlocked' and wallet == 10000 and
  backups == 1 and saves == 1)

local secret = Catalog.SECRET_DUNGEONS
assert(secret[1].Price == 5000 and secret[1].UnlockAfter == 3 and
  secret[2].Price == 12500 and secret[2].UnlockAfter == 5 and
  secret[3].Price == 25000 and secret[3].UnlockAfter == 7 and
  secret[4].Price == 45000 and secret[4].UnlockAfter == 9 and
  secret[5].Price == 70000 and secret[5].UnlockAfter == 11 and
  secret[6].Price == 100000 and secret[6].UnlockAfter == 12)

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":1,"kind":"secret-routes-v1","passed":true,"cases":8}'
