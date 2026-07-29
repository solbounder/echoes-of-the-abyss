local Recovery = {}

local DataManagerType = luanet.import_type('RogueEssence.Data.DataManager')
local FileType = luanet.import_type('System.IO.File')
local PathModType = luanet.import_type('RogueEssence.PathMod')
local SHA256Type = luanet.import_type('System.Security.Cryptography.SHA256')
local BitConverterType = luanet.import_type('System.BitConverter')

local startup_status = nil
local startup_path = nil
local startup_detail = nil

local function save_path(file_name)
  return PathModType.ModSavePath(DataManagerType.SAVE_PATH, file_name)
end

local function timestamped_path(source, label)
  local stamp = System.DateTime.UtcNow:ToString('yyyyMMddTHHmmssfffZ')
  local destination = source .. '.' .. label .. '-' .. stamp
  local counter = 1
  while FileType.Exists(destination) do
    destination = source .. '.' .. label .. '-' .. stamp .. '-' .. tostring(counter)
    counter = counter + 1
  end
  return destination
end

local function file_sha256(path)
  local algorithm = SHA256Type.Create()
  local stream = FileType.OpenRead(path)
  local ok, result = pcall(function()
    local bytes = algorithm:ComputeHash(stream)
    return string.gsub(tostring(BitConverterType.ToString(bytes)), '-', '')
  end)
  stream:Dispose()
  algorithm:Dispose()
  assert(ok, result)
  return result
end

local function quarantine(source, label, detail)
  assert(string.match(label, '^[a-z_]+$') ~= nil, 'invalid quarantine label')
  local destination = timestamped_path(source, label)
  FileType.Move(source, destination)
  PrintInfo('[EOTA] quicksave_' .. label .. ' detail=' .. tostring(detail) ..
    ' path=' .. destination)
  return destination
end

function Recovery.MainSavePath()
  return save_path(DataManagerType.SAVE_FILE_PATH)
end

function Recovery.QuicksavePath()
  return save_path(DataManagerType.QUICKSAVE_FILE_PATH)
end

function Recovery.BackupMainSave(reason)
  assert(type(reason) == 'string' and string.match(reason, '^[a-z0-9_]+$') ~= nil,
    'save backup requires a stable reason')
  local source = Recovery.MainSavePath()
  if not FileType.Exists(source) then
    PrintInfo('[EOTA] save_backup skipped=no_main_save reason=' .. reason)
    return nil, nil
  end
  local source_hash = file_sha256(source)
  local destination = source .. '.bak'
  FileType.Copy(source, destination, true)
  local backup_hash = file_sha256(destination)
  assert(source_hash == backup_hash, 'main-save backup hash mismatch')
  PrintInfo('[EOTA] save_backup_verified reason=' .. reason ..
    ' sha256=' .. backup_hash .. ' path=' .. destination)
  return destination, backup_hash
end

function Recovery.ClassifyScriptVars(vars, zone_id)
  local State = require 'echoes_of_the_abyss.state'
  local Campaign = require 'echoes_of_the_abyss.campaign'
  local eota = vars ~= nil and vars.EOTA or nil
  local meta = eota ~= nil and eota.Meta or nil
  if type(meta) ~= 'table' then
    return 'incompatible_meta', 'quicksave has no EOTA meta envelope'
  end
  if meta.SchemaVersion == 2 then
    return 'legacy_v2', 'schema-v2 expeditions used rollback and cannot resume as Risk'
  end
  local ok, err = State.ValidateMeta(meta)
  if not ok then return 'incompatible_meta', err end
  if eota.Run ~= nil then
    return 'incompatible_run', 'schema-v5 quicksave contains a legacy run envelope'
  end
  if Campaign.Get(tostring(zone_id)) ~= nil then
    return 'valid_adventure', nil
  end
  if tostring(zone_id) == Campaign.HUB_ZONE then return 'valid_hub', nil end
  return 'incompatible_zone', 'quicksave points to an unsupported campaign zone'
end

function Recovery.CheckQuicksave()
  local source = Recovery.QuicksavePath()
  if not FileType.Exists(source) then return 'absent', nil, nil end

  local replay = _DATA:LoadReplay(source, true)
  if replay == nil or replay.States.Count == 0 then
    local destination = quarantine(source, 'quarantined', 'unreadable')
    return 'quarantined', destination, 'unreadable'
  end

  local game_state = replay.States[0]
  local ok, kind, detail = pcall(function()
    local vars = LUA_ENGINE:LoadLuaTable(game_state.Save.ScriptVars)
    local zone_id = game_state.Zone ~= nil and game_state.Zone.CurrentZoneID or ''
    return Recovery.ClassifyScriptVars(vars, zone_id)
  end)
  if not ok then
    local destination = quarantine(source, 'quarantined', 'script_vars_unreadable')
    return 'quarantined', destination, tostring(kind)
  end
  if kind ~= 'valid_adventure' and kind ~= 'valid_hub' then
    local label = kind == 'legacy_v2' and 'legacy_v2' or 'quarantined'
    local destination = quarantine(source, label, kind)
    return label, destination, detail
  end
  PrintInfo('[EOTA] quicksave_valid kind=' .. kind ..
    ' states=' .. tostring(replay.States.Count))
  return 'valid', source, kind
end

function Recovery.Initialize()
  -- The journal exists only for schema-v2 rollback saves.  Keep it long enough
  -- for the compatibility service to install its receipt in the protected hub
  -- save, but never resume the matching old expedition.
  local SettlementJournal = require 'echoes_of_the_abyss.settlement_journal'
  if SettlementJournal.Exists() then
    local source = Recovery.QuicksavePath()
    if FileType.Exists(source) then
      startup_path = quarantine(source, 'legacy_v2', 'settlement_journal_pending')
      startup_status = 'legacy_v2'
    else
      startup_path = SettlementJournal.Path()
      startup_status = 'journal_pending'
    end
    startup_detail = 'settlement_journal_pending'
  else
    startup_status, startup_path, startup_detail = Recovery.CheckQuicksave()
  end
  PrintInfo('[EOTA] recovery_ready status=' .. tostring(startup_status) ..
    ' detail=' .. tostring(startup_detail))
  return startup_status, startup_path, startup_detail
end

function Recovery.StartupStatus()
  return startup_status, startup_path, startup_detail
end

function Recovery.DiscardQuicksave(reason)
  assert(type(reason) == 'string' and string.match(reason, '^[a-z0-9_]+$') ~= nil,
    'discard requires a stable reason')
  local source = Recovery.QuicksavePath()
  if not FileType.Exists(source) then return 'absent', nil end
  local destination = quarantine(source, 'discarded', reason)
  startup_status = 'discarded'
  startup_path = destination
  startup_detail = reason
  return 'discarded', destination
end

return Recovery
