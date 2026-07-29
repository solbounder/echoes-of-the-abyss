require 'origin.services.baseservice'

local Settlement = require 'echoes_of_the_abyss.settlement'

local SettlementJournal = {}

SettlementJournal.FILE_NAME = 'EOTA_RECEIPT.journal'

local DataManagerType = luanet.import_type('RogueEssence.Data.DataManager')
local DirectoryType = luanet.import_type('System.IO.Directory')
local FileType = luanet.import_type('System.IO.File')
local PathType = luanet.import_type('System.IO.Path')
local PathModType = luanet.import_type('RogueEssence.PathMod')

local function journal_path()
  return PathModType.ModSavePath(
    DataManagerType.SAVE_PATH, SettlementJournal.FILE_NAME)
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

local function block(reason)
  EOTA.SettlementJournalBlocked = tostring(reason)
  PrintInfo('[EOTA] settlement_journal_blocked reason=' .. tostring(reason))
end

local function quarantine(reason)
  local source = journal_path()
  if not FileType.Exists(source) then return nil end
  local destination = timestamped_path(source, 'quarantined')
  FileType.Move(source, destination)
  block(reason)
  PrintInfo('[EOTA] settlement_journal_quarantined reason=' .. tostring(reason) ..
    ' path=' .. destination)
  return destination
end

local function receipt_markers()
  local result = {}
  for key in luanet.each(_DATA.Save.DungeonUnlocks.Keys) do
    local marker = tostring(key)
    if string.sub(marker, 1, #Settlement.MARKER_PREFIX) == Settlement.MARKER_PREFIX then
      result[#result + 1] = marker
    end
  end
  table.sort(result)
  return result
end

function SettlementJournal.Path()
  return journal_path()
end

function SettlementJournal.Exists()
  return FileType.Exists(journal_path())
end

function SettlementJournal.Write(marker)
  local receipt, parse_err = Settlement.ReceiptFromMarker(marker)
  assert(receipt ~= nil, parse_err)
  local destination = journal_path()
  DirectoryType.CreateDirectory(PathType.GetDirectoryName(destination))
  local temporary = destination .. '.tmp'
  FileType.WriteAllText(temporary, marker)
  FileType.Move(temporary, destination, true)
  assert(FileType.ReadAllText(destination) == marker,
    'settlement journal verification failed')
  PrintInfo('[EOTA] settlement_journal_written sequence=' ..
    tostring(receipt.RunSequence) .. ' checksum=' .. receipt.Checksum)
  return destination
end

function SettlementJournal.Clear(expected_marker)
  local path = journal_path()
  if not FileType.Exists(path) then return false end
  local marker = FileType.ReadAllText(path)
  if expected_marker ~= nil then
    assert(marker == expected_marker,
      'refusing to clear a different settlement journal receipt')
  end
  FileType.Delete(path)
  PrintInfo('[EOTA] settlement_journal_cleared')
  return true
end

function SettlementJournal.AssertRunAllowed()
  assert(EOTA.SettlementJournalBlocked == nil,
    'settlement journal is blocked: ' .. tostring(EOTA.SettlementJournalBlocked))
  assert(not SettlementJournal.Exists(),
    'a pending settlement journal must be recovered before starting another run')
end

function SettlementJournal.RecoverIntoSave()
  local path = journal_path()
  if not FileType.Exists(path) then return false, 'absent' end
  -- EndGame itself reloads the protected checkpoint and emits LoadSavedData.
  -- In the process that created this journal, let the normal rollback finish;
  -- intervening here would replace ZoneManager while its coroutine is active.
  -- A restarted process has no PendingSettlementMarker and takes the recovery
  -- path below.
  if EOTA.PendingSettlementMarker ~= nil then
    PrintInfo('[EOTA] settlement_journal_deferred reason=in_process_handoff')
    return false, 'in_process_handoff'
  end
  assert(_DATA ~= nil and _DATA.Save ~= nil,
    'settlement journal recovery requires a loaded Quest save')

  local marker = FileType.ReadAllText(path)
  local receipt, parse_err = Settlement.ReceiptFromMarker(marker)
  if receipt == nil then
    quarantine('invalid_receipt_' .. tostring(parse_err))
    return false, parse_err
  end

  -- This service runs before schema-v3 migration.  Calling State.Ensure here
  -- would remove the v2 settlement sequence fields before the receipt can be
  -- installed in the protected hub save.  Validate only the legacy boundary;
  -- State.Ensure drains the persisted marker and performs the actual migration
  -- in the next service callback.
  local meta = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Meta or nil
  if type(meta) ~= 'table' or meta.SchemaVersion ~= 2 or
      (SV.EOTA.Run ~= nil and SV.EOTA.Run.Active == true) then
    quarantine('legacy_hub_state_not_clean')
    return false, 'legacy_hub_state_not_clean'
  end
  if receipt.RunSequence <= meta.LastSettledRunSequence then
    SettlementJournal.Clear(marker)
    PrintInfo('[EOTA] settlement_journal_stale sequence=' ..
      tostring(receipt.RunSequence) .. ' last_settled=' ..
      tostring(meta.LastSettledRunSequence))
    return false, 'already_settled'
  end
  if receipt.RunSequence >= meta.NextRunSequence then
    quarantine('unallocated_sequence')
    return false, 'unallocated_sequence'
  end

  local markers = receipt_markers()
  if #markers > 1 or (#markers == 1 and markers[1] ~= marker) then
    quarantine('ambiguous_receipt_markers')
    return false, 'ambiguous_receipt_markers'
  end

  if #markers == 0 then
    local Recovery = require 'echoes_of_the_abyss.recovery'
    local protected_state = _DATA:LoadMainGameState(false)
    if protected_state == nil or protected_state.Save == nil or
        protected_state.Zone == nil then
      quarantine('protected_checkpoint_unreadable')
      return false, 'protected_checkpoint_unreadable'
    end
    Recovery.BackupMainSave('recover_receipt_journal')
    -- Preserve the checkpoint's serialized Ground/Zone state.  Calling
    -- SaveMainGameState from the title scene would instead serialize the
    -- title's empty ZoneManager and make Continue unusable.
    protected_state.Save:CompleteDungeon(marker)
    _DATA:SaveGameState(protected_state)
    _DATA.Save:CompleteDungeon(marker)
  end
  assert(_DATA.Save.DungeonUnlocks:ContainsKey(marker),
    'settlement journal receipt was not installed in the hub save')
  SettlementJournal.Clear(marker)
  PrintInfo('[EOTA] settlement_journal_recovered sequence=' ..
    tostring(receipt.RunSequence) .. ' checksum=' .. receipt.Checksum ..
    ' marker_preexisting=' .. tostring(#markers == 1))
  return true, receipt
end

local JournalService = Class('EotaSettlementJournalService', BaseService)

function JournalService:Subscribe(mediator)
  mediator:Subscribe('EotaSettlementJournalService', EngineServiceEvents.LoadSavedData,
    function() SettlementJournal.RecoverIntoSave() end)
end

SCRIPT:AddService('EotaSettlementJournalService', JournalService:new())

return SettlementJournal
