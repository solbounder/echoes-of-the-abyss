$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$objective = Get-Content -Raw (Join-Path $root 'quest/Echoes_of_the_Abyss/Data/Script/echoes_of_the_abyss/sidebar_objective.lua')
$service = Get-Content -Raw (Join-Path $root 'quest/Echoes_of_the_Abyss/Data/Script/echoes_of_the_abyss/services/sidebar_objective/init.lua')
$main = Get-Content -Raw (Join-Path $root 'quest/Echoes_of_the_Abyss/Data/Script/echoes_of_the_abyss/main.lua')
$english = Get-Content -Raw (Join-Path $root 'quest/Echoes_of_the_Abyss/Strings/strings.resx')
$german = Get-Content -Raw (Join-Path $root 'quest/Echoes_of_the_Abyss/Strings/strings.de.resx')

function Require-Match([string] $Text, [string] $Pattern, [string] $Message) {
  if ($Text -notmatch $Pattern) { throw $Message }
}

Require-Match $main "(?s)if sidebar_supported then.*require 'echoes_of_the_abyss\.services\.sidebar_objective'.*end" 'sidebar objective service is not guarded by desktop runtime support'
Require-Match $main 'local sidebar_supported = runtime_version == 3 and not is_android' 'Android sidebar guard is missing'
foreach ($api in @('Campaign\.DeepestUnlockedIncomplete\(\)', 'Campaign\.CompletedCount\(\)', 'Campaign\.NextRecommendedLevel\(\)', 'Campaign\.ZoneName\(', 'Campaign\.BossNames\(', 'Campaign\.IsBossKnown\(', 'Campaign\.Get\(')) {
  Require-Match $objective $api "missing required campaign API: $api"
}
Require-Match $objective 'GAME:SetSidebarObjective\(' 'sidebar objective never calls SetSidebarObjective'
Require-Match $objective 'GAME:ClearSidebarObjective\(' 'sidebar objective never calls ClearSidebarObjective'
Require-Match $service 'EngineServiceEvents\.Deinit' 'sidebar objective misses deinit cleanup event'
Require-Match $service 'EngineServiceEvents\.LoadSavedData' 'sidebar objective misses save-load refresh event'
Require-Match $service 'EngineServiceEvents\.DungeonMapInit' 'sidebar objective misses dungeon-map refresh event'
Require-Match $service 'EngineServiceEvents\.DungeonFloorExit' 'sidebar objective misses floor-exit refresh event'
Require-Match $service 'EngineServiceEvents\.Update' 'sidebar objective misses runtime refresh event'
Require-Match $service 'self\.update_ticks = \(self\.update_ticks \+ 1\) % 30' 'sidebar objective update polling is not throttled'
Require-Match $service '(?s)function SidebarObjectiveService:OnDeinit\(\).*SidebarObjective\.Clear\(\)' 'sidebar objective is not cleared during deinit'
Require-Match $service "(?s)EngineServiceEvents\.Deinit,.*self:OnDeinit\(\)" 'deinit cleanup is not subscribed'
Require-Match $objective "intro\.flow_phase ~= 'complete'" 'pre-intro prologue objective guard is missing'
Require-Match $objective 'STRINGS:LocaleCode\(\)' 'language changes do not invalidate the objective cache'
Require-Match $objective 'if Campaign\.IsBossKnown\(entry\.Id\) then' 'boss name is not guarded by IsBossKnown'
if ($objective -match 'SV\.EOTA\.[A-Za-z_]+\s*=') { throw 'sidebar objective must not write EOTA save data' }
foreach ($key in @('EOTA_SIDEBAR_HEADING', 'EOTA_SIDEBAR_PROLOGUE', 'EOTA_SIDEBAR_EXPEDITION', 'EOTA_SIDEBAR_COMPLETION', 'EOTA_SIDEBAR_FLOOR', 'EOTA_SIDEBAR_BOSS')) {
  Require-Match $english ('name="' + $key + '"') "missing English sidebar string: $key"
  Require-Match $german ('name="' + $key + '"') "missing German sidebar string: $key"
}

Write-Host 'Sidebar objective static checks passed.'
