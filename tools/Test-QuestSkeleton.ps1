[CmdletBinding()]
param(
    [string]$QuestRoot
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($QuestRoot)) {
    $QuestRoot = Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss'
}
$quest = [IO.Path]::GetFullPath($QuestRoot)
$manifestPath = Join-Path $quest 'Mod.xml'
$mainPath = Join-Path $quest 'Data\Script\echoes_of_the_abyss\main.lua'
$servicePath = Join-Path $quest 'Data\Script\echoes_of_the_abyss\services\run_service\init.lua'

[xml]$manifest = Get-Content -LiteralPath $manifestPath -Raw
$header = $manifest.Header
if ($header.ModType -cne 'Quest' -or
    $header.Namespace -cne 'echoes_of_the_abyss' -or
    $header.Version -cne '0.8.6' -or
    $header.GameVersion -cne '0.8.12.0' -or
    [string]::IsNullOrWhiteSpace($header.UUID)) {
    throw 'Quest manifest does not match the schema-v10 campaign contract.'
}

$main = [IO.File]::ReadAllText($mainPath)
$service = [IO.File]::ReadAllText($servicePath)
foreach ($needle in @(
    'GAME:GetEotaRuntimeContract()',
    'System.OperatingSystem.IsAndroid()',
    'if runtime_version ~= 3 and not generator_compatibility then',
    'local sidebar_supported = runtime_version == 3 and not is_android',
    'Play Echoes of the Abyss.cmd',
    "EOTA.State = require 'echoes_of_the_abyss.state'",
    "EOTA.Attempt = require 'echoes_of_the_abyss.attempt'",
    "EOTA.Campaign = require 'echoes_of_the_abyss.campaign'",
    "EOTA.Shop = require 'echoes_of_the_abyss.shop'",
    "EOTA.Run = require 'echoes_of_the_abyss.run'",
    "EOTA.Construction = require 'echoes_of_the_abyss.construction'",
    "EOTA.Missions = require 'echoes_of_the_abyss.missions'",
    "require 'echoes_of_the_abyss.services.run_service'",
    'schema=10 mode=persistent_campaign stakes=progress')) {
    if ($main.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Canonical main.lua is missing '$needle'."
    }
}

if ($main -notmatch "(?s)if sidebar_supported then\s+EOTA\.SidebarObjective = require 'echoes_of_the_abyss\.sidebar_objective'\s+require 'echoes_of_the_abyss\.services\.sidebar_objective'\s+end") {
    throw 'Desktop-only sidebar modules are not guarded from the Android runtime.'
}

foreach ($retired in @(
    'echoes_of_the_abyss.rewards', 'echoes_of_the_abyss.decisions',
    'echoes_of_the_abyss.passives', 'echoes_of_the_abyss.provisions',
    'echoes_of_the_abyss.rebalance', 'echoes_of_the_abyss.rng',
    'echoes_of_the_abyss.services.spike_service')) {
    if ($main.IndexOf($retired, [StringComparison]::Ordinal) -ge 0) {
        throw "Canonical main.lua still loads retired module '$retired'."
    }
}

foreach ($needle in @(
    "SCRIPT:AddService('EotaRunService'",
    "local RunService = Class('EotaRunService', BaseService)",
    'function RunService:Subscribe(mediator)',
    'EngineServiceEvents.NewGame',
    'EngineServiceEvents.DungeonMapInit',
    'EngineServiceEvents.DungeonFloorExit',
    'EngineServiceEvents.Update')) {
    if ($service.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Production lifecycle service is missing '$needle'."
    }
}
if ($service.IndexOf('EOTA_AUTORUN_', [StringComparison]::Ordinal) -ge 0) {
    throw 'Production lifecycle service contains retired autorun controls.'
}

[pscustomobject]@{
    Quest = 'Echoes_of_the_Abyss'
    Manifest = 'Quest / echoes_of_the_abyss / 0.8.6 / PMDO 0.8.12.0'
    Schema = 10
    Lifecycle = 'persistent campaign / native Progress'
    ProductionService = 'EotaRunService'
}
