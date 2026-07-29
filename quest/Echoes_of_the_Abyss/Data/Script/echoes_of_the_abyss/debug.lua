local Campaign = require 'echoes_of_the_abyss.campaign'
local Export = require 'echoes_of_the_abyss.export'
local Facilities = require 'echoes_of_the_abyss.facilities'
local Population = require 'echoes_of_the_abyss.population'
local Recovery = require 'echoes_of_the_abyss.recovery'
local Run = require 'echoes_of_the_abyss.run'
local State = require 'echoes_of_the_abyss.state'

local Debug = {}
local RESET_TOKEN = 'RESET-EOTA-META'

local function assert_dev_mode()
  assert(_DIAG.DevMode == true, 'EOTA.Debug is available only in developer mode')
end

function Debug.StartDungeon(dungeon_id)
  assert_dev_mode()
  local entry = Campaign.Get(dungeon_id)
  assert(entry ~= nil, 'unknown debug dungeon ' .. tostring(dungeon_id))
  if not Campaign.IsUnlocked(dungeon_id) then GAME:UnlockDungeon(dungeon_id) end
  Run.Start(dungeon_id)
end

function Debug.StartDungeonFloor(dungeon_id, floor_index)
  assert_dev_mode()
  local entry = Campaign.Get(dungeon_id)
  assert(entry ~= nil, 'unknown debug dungeon ' .. tostring(dungeon_id))
  if not Campaign.IsUnlocked(dungeon_id) then GAME:UnlockDungeon(dungeon_id) end
  Run.DebugStartAtFloor(dungeon_id, floor_index)
end

function Debug.StartDungeonSegment(dungeon_id, segment_id, map_id)
  assert_dev_mode()
  local entry = Campaign.Get(dungeon_id)
  assert(entry ~= nil, 'unknown debug dungeon ' .. tostring(dungeon_id))
  if not Campaign.IsUnlocked(dungeon_id) then GAME:UnlockDungeon(dungeon_id) end
  Run.DebugStartAtSegment(dungeon_id, segment_id, map_id)
end

function Debug.BootstrapNewGame(hero_id)
  assert_dev_mode()
  local species = string.match(tostring(hero_id), '^origin:(.+)$') or
    tostring(hero_id or 'phantump')
  assert(species == 'phantump' or species == 'numel' or species == 'wimpod',
    'unsupported bootstrap hero: ' .. tostring(hero_id))
  assert(_DATA.Save == nil, 'bootstrap requires an empty quest save')

  -- A fixed signed-64-bit-safe value keeps automated bootstrap reproducible;
  -- adventure decisions themselves use PMDO's save/map RNGs.
  local progress_seed = 0x107A000000000001
  local uuid = string.upper(System.Guid.NewGuid():ToString())
  _DATA:SetProgress(RogueEssence.Data.MainProgress(progress_seed, uuid))
  _DATA.Save:UpdateVersion()
  _DATA.Save:UpdateOptions()
  _DATA.Save.StartDate = 'EOTA_AUTOMATED_TEST'
  _DATA.Save.ActiveTeam = RogueEssence.Dungeon.ExplorerTeam()
  local monster_id = RogueEssence.Dungeon.MonsterID(
    species, 0, 'normal', Gender.Male)
  local character = _DATA.Save.ActiveTeam:CreatePlayer(
    RogueElements.MathUtils.Rand, monster_id, 5, '',
    _DATA.Start.Personality)
  character.Nickname = ''
  character.IsFounder = true
  _DATA.Save.ActiveTeam.Players:Add(character)
  LUA_ENGINE:OnNewGame()
  PrintInfo('[EOTA] debug_new_game hero=' .. species .. ' schema=9 level=5')
  GAME:EnterZone(_DATA.Start.Map.ID, _DATA.Start.Map.StructID.Segment,
    _DATA.Start.Map.StructID.ID, _DATA.Start.Map.EntryPoint)
end

function Debug.ForceOutcome(outcome)
  assert_dev_mode()
  local zone_id = tostring(_ZONE.CurrentZoneID)
  assert(Campaign.Get(zone_id) ~= nil,
    'debug outcome requires a campaign dungeon')
  local result_type = RogueEssence.Data.GameProgress.ResultType
  local result = outcome == 'victory' and result_type.Cleared or
    (outcome == 'abandon' and result_type.GaveUp or result_type.Failed)
  Run.FinishSegment(zone_id, result)
end

function Debug.ExportState()
  assert_dev_mode()
  local json = Export.State()
  PrintInfo('[EOTA] state_json=' .. json)
  return json
end

function Debug.GrantMoney(amount)
  assert_dev_mode()
  assert(math.type(amount) == 'integer' and amount > 0,
    'debug money grant requires a positive whole amount')
  State.AssertHubClean()
  Recovery.BackupMainSave('debug_grant_money')
  GAME:AddToPlayerMoney(amount)
  GAME:GroundSave()
  local balance = GAME:GetPlayerMoney()
  PrintInfo('[EOTA] debug_money_granted amount=' .. tostring(amount) ..
    ' balance=' .. tostring(balance))
  return balance
end

function Debug.PreviewTownRank(rank)
  assert_dev_mode()
  assert(math.type(rank) == 'integer' and rank >= 0 and rank <= 5,
    'town visual preview requires rank 0 through 5')
  State.AssertHubClean()
  local map = GAME:GetCurrentGround()
  assert(map ~= nil and map.AssetName == 'eota_echohaven',
    'town visual preview requires the Echohaven Ground')
  local meta = SV.EOTA.Meta
  local victories, tokens, money = meta.TotalVictories,
    meta.ExpansionTokens, _DATA.Save.ActiveTeam.Money
  local preview = {
    TownDevelopmentPoints = math.floor(rank * (rank + 1) / 2),
    FacilityLevels = {}
  }
  for index = 1, #State.FACILITY_ORDER do
    local id = State.FACILITY_ORDER[index]
    preview.FacilityLevels[id] = meta.FacilityLevels[id]
  end
  preview.FacilityLevels.Storage = rank >= 1 and 1 or 0
  preview.FacilityLevels.Bank = rank >= 2 and 1 or 0
  preview.FacilityLevels.Electivire = rank >= 3 and 1 or 0
  preview.FacilityLevels.Audino = rank >= 4 and 1 or 0
  preview.FacilityLevels.Spinda = rank >= 5 and 1 or 0
  preview.FacilityLevels.Noctowl = rank >= 3 and 1 or 0
  preview.FacilityLevels.Klefki = rank >= 4 and 1 or 0
  preview.FacilityLevels.Kirlia = rank >= 5 and 1 or 0
  local result = Facilities.ApplyVisualState(preview)
  Population.ApplyVisualState(preview)
  Facilities.VerifyVisualState(map, preview)
  Population.VerifyVisualState(map, preview)
  assert(meta.TotalVictories == victories and
    meta.ExpansionTokens == tokens and _DATA.Save.ActiveTeam.Money == money,
    'town visual preview mutated persistent state')
  EOTA.Debug.PreviewMeta = preview
  EOTA.HubVisualPreviewRank = rank
  PrintInfo('[EOTA] hub_visual_preview rank=' .. tostring(rank) ..
    ' persisted=false')
  return result
end

Debug.PreviewTownTier = Debug.PreviewTownRank

function Debug.ResetTestMeta(confirm_token)
  assert_dev_mode()
  assert(confirm_token == RESET_TOKEN, 'confirmation token rejected')
  State.AssertHubClean()
  State.ResetMeta()
  PrintInfo('[EOTA] test meta reset')
end

return Debug
