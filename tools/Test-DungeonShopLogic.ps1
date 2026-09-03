[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$eventScript = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss\event_mapgen.lua'
$eventText = [IO.File]::ReadAllText($eventScript, [Text.Encoding]::UTF8)
foreach ($needle in @(
    'function ZONE_GEN_SCRIPT.EotaSpawnDungeonShop',
    "SV.EOTA.Meta.FacilityLevels.Kecleon",
    'PMDC.LevelGen.ShopStep`1',
    "SecurityStatus = 'shop_security'",
    "BattleScriptEventType('ShopkeeperInteract')",
    'RogueElements.Priority(4, 2)',
    'PMDC.LevelGen.MobSpawnBoost',
    'PMDC.LevelGen.MobSpawnInv',
    'PMDC.Data.MonsterFormData',
    'RoomFilterComponent',
    'ImmutableRoom',
    'NoEventRoom'
)) {
    if (-not $eventText.Contains($needle)) {
        throw "Dungeon shop native runtime contract is missing '$needle'."
    }
}

$manifest = Get-Content (Join-Path $repoRoot 'assets\source\abyss-map\route.json') -Raw |
    ConvertFrom-Json
$zoneRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Zone'
$hookCount = 0
foreach ($route in $manifest.routes) {
    $zone = (Get-Content (Join-Path $zoneRoot ($route.id + '.json')) -Raw |
        ConvertFrom-Json).Object
    $hooks = @($zone.Segments[0].ZoneSteps | Where-Object {
        $_.'$type' -ceq 'RogueEssence.LevelGen.ScriptZoneStep, RogueEssence' -and
        $_.Script -ceq 'EotaSpawnDungeonShop'
    })
    if ($hooks.Count -ne 1 -or
        $hooks[0].ArgTable -notmatch 'RegularFloors = [1-9][0-9]*' -or
        $hooks[0].ArgTable -notmatch 'ProgressionOrder = [1-9][0-9]*') {
        throw "Dungeon shop hook contract failed for '$($route.id)'."
    }
    $hookCount++
}
if ($hookCount -ne 19) { throw 'Dungeon shop must cover 13 main and six secret routes.' }

if (-not (Test-Path -LiteralPath $DotNet)) { $DotNet = (Get-Command dotnet -ErrorAction Stop).Source }
$output = @(& $DotNet run --project (Join-Path $repoRoot 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj') --configuration Release "-p:PMDOUpstreamRoot=$UpstreamRoot" -- (Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script') (Join-Path $repoRoot 'tests\dungeon_shop_harness.lua') 2>&1)
if ($LASTEXITCODE -ne 0) { throw "Dungeon shop harness failed:`n$($output -join [Environment]::NewLine)" }
$line = $output | Where-Object { $_.ToString().StartsWith('[EOTA] module_harness_result=') } | Select-Object -Last 1
if ($null -eq $line -or $line -notmatch '"kind":"dungeon-shop-v1"' -or $line -notmatch '"passed":true') { throw 'Dungeon shop harness returned an invalid result.' }
[pscustomobject]@{ DungeonShop=$true; Routes=$hookCount; Passed=$true }
