[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$questRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'
$scriptRoot = Join-Path $questRoot 'Data\Script\echoes_of_the_abyss'

$campaign = [IO.File]::ReadAllText((Join-Path $scriptRoot 'campaign.lua'))
$run = [IO.File]::ReadAllText((Join-Path $scriptRoot 'run.lua'))
$main = [IO.File]::ReadAllText((Join-Path $scriptRoot 'main.lua'))
$service = [IO.File]::ReadAllText((Join-Path $scriptRoot 'services\run_service\init.lua'))
$attempt = [IO.File]::ReadAllText((Join-Path $scriptRoot 'attempt.lua'))

$entryPattern = "(?s)Id = '(eota_[a-z0-9_]+)',\s*SourceId = '([a-z0-9_]+)',\s*Level = ([0-9]+),\s*BossMap = '([a-z0-9_]+)'"
$matches = [regex]::Matches($campaign, $entryPattern)
if ($matches.Count -ne 13) {
    throw "Expected the released level 6 to 100 campaign to contain thirteen dungeons; got $($matches.Count)."
}
if ([int]$matches[0].Groups[3].Value -ne 6) {
    throw 'The released campaign must begin with the level 6 Bramble Woods entry.'
}

$zoneIndex = (Get-Content -LiteralPath (Join-Path $questRoot 'Data\Zone\index.idx') -Raw |
    ConvertFrom-Json).Object
$previousLevel = 0
$ids = @()
foreach ($match in $matches) {
    $id = $match.Groups[1].Value
    $source = $match.Groups[2].Value
    $level = [int]$match.Groups[3].Value
    $boss = $match.Groups[4].Value
    if ($level -le $previousLevel) { throw "Campaign levels are not increasing at '$id'." }
    $previousLevel = $level
    $ids += $id

    if ($null -eq $zoneIndex.$id) { throw "Campaign zone '$id' is absent from the zone index." }
    $zoneFile = Join-Path $questRoot "Data\Zone\$id.json"
    $zoneScript = Join-Path $scriptRoot "zone\$id\init.lua"
    foreach ($path in @($zoneFile, $zoneScript)) {
        if (-not (Test-Path -LiteralPath $path)) { throw "Campaign file is missing: $path" }
    }
    $adapter = [IO.File]::ReadAllText($zoneScript)
    foreach ($needle in @(
        "local ZONE_ID = '$id'",
        "local BOSS_MAP = '$boss'",
        'EOTA.Run.FinishSegment(ZONE_ID, result)')) {
        if ($adapter.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
            throw "Campaign adapter '$id' is missing '$needle'."
        }
    }
    if ($adapter.IndexOf('SV.base_town', [StringComparison]::Ordinal) -ge 0 -or
        $adapter.IndexOf("require 'origin.story", [StringComparison]::Ordinal) -ge 0) {
        throw "Campaign adapter '$id' still loads Origins story state."
    }
}
if ($previousLevel -ne 100 -or
    $campaign.IndexOf("Level = 100, BossMap = 'boss_dragon_1', Derived = true, Final = true",
        [StringComparison]::Ordinal) -lt 0) {
    throw 'The released campaign must end in the explicit level-100 final dungeon.'
}

foreach ($needle in @(
    'DungeonStakes.Progress', 'GAME:GroundSave()', 'GAME:EnterDungeon(',
    'GAME:EndDungeonRun(', 'State.ResetShopRefreshCount()',
    'Attempt.Start(dungeon_id)', 'Attempt.Finish(result)',
    'GAME:UnlockDungeon(entry.NextId)',
    'settlement=pending_hub_reconcile')) {
    if ($run.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Persistent campaign lifecycle is missing '$needle'."
    }
}
foreach ($retired in @(
    'DungeonStakes.None', 'DungeonStakes.Risk', 'BeginGame(', 'CreateOffer(', 'RewardStep',
    'RelicIds', 'UpgradeIds', 'SeedHex', 'PreparedProvision')) {
    if ($run.IndexOf($retired, [StringComparison]::Ordinal) -ge 0) {
        throw "Persistent campaign run.lua still contains retired contract '$retired'."
    }
}

foreach ($needle in @(
    'BankAtStart =', 'FloorsCleared = 0', 'function Attempt.MarkFloorExit(',
    'function Attempt.GetInterest(', 'function Attempt.Reconcile()',
    'FirstClearEligible = not rewarded',
    'State.ApplyBossVictory(meta, envelope.DungeonId,',
    'Construction.CompleteNext(meta)',
    'meta.LastSettledAttemptSequence = envelope.Sequence')) {
    if ($attempt.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Persistent attempt settlement is missing '$needle'."
    }
}

foreach ($retiredRequire in @(
    'echoes_of_the_abyss.rewards', 'echoes_of_the_abyss.decisions',
    'echoes_of_the_abyss.passives', 'echoes_of_the_abyss.provisions',
    'echoes_of_the_abyss.rebalance', 'echoes_of_the_abyss.rng')) {
    if (($main + $service).IndexOf($retiredRequire, [StringComparison]::Ordinal) -ge 0) {
        throw "Production startup still requires '$retiredRequire'."
    }
}

$itemIndex = (Get-Content -LiteralPath (Join-Path $questRoot 'Data\Item\index.idx') -Raw |
    ConvertFrom-Json).Object
$customItems = @($itemIndex.PSObject.Properties | Where-Object { -not $_.Name.StartsWith('$') })
if ($customItems.Count -ne 0) {
    throw "Retired custom items remain indexed: $($customItems.Name -join ', ')."
}
if (@(Get-ChildItem -LiteralPath (Join-Path $questRoot 'Data\Item') -Filter 'relic_*.json' -File).Count -ne 0) {
    throw 'Retired relic item files remain in the Quest package.'
}

[pscustomobject]@{
    Dungeons = $matches.Count
    Levels = '6-100'
    ZoneIds = $ids -join ','
    Stakes = 'Progress'
    PersistentNativeProgress = $true
    CustomItems = 0
    Passed = $true
}
