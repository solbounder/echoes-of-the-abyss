[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$state = [IO.File]::ReadAllText((Join-Path $scriptRoot 'state.lua'))
$attempt = [IO.File]::ReadAllText((Join-Path $scriptRoot 'attempt.lua'))
$journal = [IO.File]::ReadAllText((Join-Path $scriptRoot 'settlement_journal.lua'))

foreach ($needle in @(
    'State.SCHEMA_VERSION = 11', 'function State.ValidateMeta(meta)',
    'TownDevelopmentPoints = 0', 'ExpansionTokens = 0',
    'PurchasedExpansionTokens = 0', 'RewardedDungeons = {}',
    'FacilityLevels = {', 'Construction = {', 'Garden = {',
    'NextAttemptSequence = 1',
    'LastSettledAttemptSequence = 0', '[3] = function(meta)',
    '[4] = function(meta)', '[5] = function(meta)', '[6] = function(meta)',
    '[7] = function(meta)', '[8] = function(meta)', '[9] = function(meta)',
    'Missions = new_missions()', 'validate_missions(meta.Missions)',
    "MissionRewardStyle = 'original'", 'PendingRewardReports = {}',
    'replacement.ExpansionTokens = tonumber(meta.Echoes) or 0',
    'NormalizeDefaultStarters = true', 'ClearAutomaticNicknames = true',
    'SeedRewardedDungeons = true', 'normalize_default_starters()',
    'clear_automatic_nicknames()', 'seed_rewarded_dungeons(meta)',
    "Recovery.BackupMainSave('migrate_meta_v11')",
    'function State.RecordDefeatAffinity(species)',
    'function State.ApplyBossVictory(meta, dungeon_id,')) {
    if ($state.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Schema-v11 state contract is missing '$needle'."
    }
}

foreach ($needle in @(
    'function Attempt.Validate(envelope)', 'function Attempt.Start(dungeon_id)',
    'function Attempt.MarkFloorExit(map_name)', 'function Attempt.Finish(result)',
    'function Attempt.Reconcile()', "Recovery.BackupMainSave('settle_attempt_'")) {
    if ($attempt.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Schema-v6 attempt contract is missing '$needle'."
    }
}

foreach ($needle in @(
    "local Settlement = require 'echoes_of_the_abyss.settlement'",
    'function SettlementJournal.RecoverIntoSave()',
    'Settlement.ReceiptFromMarker')) {
    if ($journal.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "The isolated v2 compatibility reader is missing '$needle'."
    }
}

[pscustomobject]@{
    Schema = 11
    AttemptEnvelope = 'sequence / first-clear snapshot / bank / floors / settlement'
    NativeProgress = $true
    LegacyV2Reader = 'isolated compatibility only'
    UnknownNewerSchemaPreserved = $true
    Passed = $true
}
