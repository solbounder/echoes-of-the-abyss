[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64-eota-v6-full-20260720'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$questRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'
$itemPath = Join-Path $questRoot 'Data\Item\seed_empowerment.json'
$statusPath = Join-Path $questRoot 'Data\Status\eota_awakened.json'
$item = ([IO.File]::ReadAllText($itemPath, [Text.Encoding]::UTF8) |
    ConvertFrom-Json).Object
$status = ([IO.File]::ReadAllText($statusPath, [Text.Encoding]::UTF8) |
    ConvertFrom-Json).Object
$pokemonName = 'Pok' + [char]0x00E9 + 'mon'
$expectedItemDe = 'Ein seltener Samen, der ein ' + $pokemonName +
    ' bis zum K. o. oder einem negativen Status erwachen l' +
    [char]0x00E4 + 'sst.'
$expectedStatusDe = 'Attacken verfehlen nie und ung' + [char]0x00FC +
    'nstige Typenverh' + [char]0x00E4 +
    'ltnisse werden neutralisiert. Ein negativer Status oder K. o. beendet das Erwachen.'

if ($item.Name.DefaultText -cne 'Empowerment Seed' -or
    $item.Name.LocalTexts.de -cne 'Erkenntnissamen' -or
    $item.Desc.DefaultText -cne (
        'A rare seed that awakens a ' + $pokemonName +
        ' until it faints or gains a bad status.') -or
    $item.Desc.LocalTexts.de -cne $expectedItemDe -or
    $item.Sprite -cne 'Seed_White' -or $item.Price -ne 125 -or
    $item.UsageType -ne 4 -or
    @($item.ItemStates | Where-Object { $_.'$type' -ceq 'PMDC.Dungeon.SeedState, PMDC' }).Count -ne 1) {
    throw 'The Empowerment Seed is outside its item contract.'
}
$hits = @($item.UseEvent.OnHits)
if ($hits.Count -ne 2 -or
    $hits[0].Value.'$type' -cne 'RogueEssence.Dungeon.BattleScriptEvent, RogueEssence' -or
    $hits[0].Value.Script -cne 'EotaApplyAwakening' -or
    $hits[1].Value.'$type' -cne 'PMDC.Dungeon.RestoreBellyEvent, PMDC' -or
    $hits[1].Value.Heal -ne 3) {
    throw 'The Empowerment Seed use event is outside its contract.'
}

if ($status.Name.DefaultText -cne 'Awakened' -or
    $status.Name.LocalTexts.de -cne 'Erwacht' -or
    $status.Desc.LocalTexts.de -cne $expectedStatusDe -or
    $status.CarryOver -ne $true -or $status.MenuName -ne $true -or
    @($status.StatusStates).Count -ne 0 -or
    @($status.OnTurnEnds).Count -ne 0) {
    throw 'The Awakened status persistence contract is invalid.'
}
function Assert-Event([object[]]$Events, [string]$Type, [string]$Script) {
    $matches = @($Events | Where-Object {
        $_.Value.'$type' -ceq $Type -and
        ([string]::IsNullOrEmpty($Script) -or $_.Value.Script -ceq $Script)
    })
    if ($matches.Count -ne 1) {
        throw "Expected exactly one $Type/$Script event."
    }
}
Assert-Event @($status.OnStatusAdds) `
    'RogueEssence.Dungeon.StatusScriptEvent, RogueEssence' `
    'EotaAwakeningStatusAdded'
Assert-Event @($status.OnStatusAdds) `
    'RogueEssence.Dungeon.StatusScriptEvent, RogueEssence' `
    'EotaAwakeningBadStatusAdded'
$badEvent = @($status.OnStatusAdds | Where-Object {
    $_.Value.Script -ceq 'EotaAwakeningBadStatusAdded'
})[0]
if (@($badEvent.Key.str)[0] -ne 100) {
    throw 'Bad-status cancellation must run in priority tier 100.'
}
Assert-Event @($status.OnStatusRemoves) `
    'RogueEssence.Dungeon.StatusScriptEvent, RogueEssence' `
    'EotaAwakeningStatusRemoved'
Assert-Event @($status.OnMapStarts) `
    'RogueEssence.Dungeon.SingleCharScriptEvent, RogueEssence' `
    'EotaAwakeningMapStart'
Assert-Event @($status.OnDeaths) `
    'RogueEssence.Dungeon.SingleCharScriptEvent, RogueEssence' `
    'EotaAwakeningDeath'
Assert-Event @($status.OnActions) 'PMDC.Dungeon.SureShotEvent, PMDC' ''
Assert-Event @($status.UserElementEffects) `
    'PMDC.Dungeon.NoImmunityEvent, PMDC' ''
Assert-Event @($status.UserElementEffects) `
    'PMDC.Dungeon.NoResistanceEvent, PMDC' ''

$itemIndex = (Get-Content -LiteralPath (Join-Path $questRoot 'Data\Item\index.idx') -Raw |
    ConvertFrom-Json).Object
$statusIndex = (Get-Content -LiteralPath (Join-Path $questRoot 'Data\Status\index.idx') -Raw |
    ConvertFrom-Json).Object
if ($null -eq $itemIndex.seed_empowerment -or
    $null -eq $statusIndex.eota_awakened) {
    throw 'Awakening item/status indices are incomplete.'
}

$scriptRoot = Join-Path $questRoot 'Data\Script\echoes_of_the_abyss'
$scripts = @(
    'awakening.lua', 'event_battle.lua', 'event_misc.lua', 'event_single.lua',
    'event.lua', 'main.lua'
) | ForEach-Object { Get-Content -LiteralPath (Join-Path $scriptRoot $_) -Raw }
$joined = $scripts -join "`n"
foreach ($needle in @(
        "status:LoadFromData()", 'EotaAwakeningStatusAdded',
        'EotaAwakeningBadStatusAdded', 'EotaAwakeningStatusRemoved',
        'EotaAwakeningMapStart', 'EotaAwakeningDeath',
        "dragon_ascent", 'DataManager.Instance.DefaultSkin')) {
    if ($joined.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Awakening scripts are missing '$needle'."
    }
}

$mapping = @{
    charizard=1; alakazam=1; gengar=1; steelix=1; aerodactyl=1; mewtwo=2;
    houndoom=1; tyranitar=1; sceptile=1; gardevoir=1; gallade=1; sableye=1;
    mawile=1; medicham=1; manectric=1; camerupt=1; altaria=1; banette=1;
    absol=1; glalie=1; latias=1; latios=1; rayquaza=1; lopunny=1; lucario=1;
    kyogre=1; groudon=1
}
foreach ($species in $mapping.Keys) {
    $monsterPath = Join-Path $RuntimeRoot "Data\Monster\$species.json"
    $monster = (Get-Content -LiteralPath $monsterPath -Raw | ConvertFrom-Json).Object
    $form = @($monster.Forms)[$mapping[$species]]
    if ($null -eq $form -or [string]::IsNullOrWhiteSpace($form.FormName.DefaultText)) {
        throw "Awakening target form is absent: $species/$($mapping[$species])."
    }
}

$routeManifest = Get-Content -LiteralPath (
    Join-Path $repoRoot 'assets\source\abyss-map\route.json') -Raw |
    ConvertFrom-Json
$seedRoutes = @($routeManifest.routes | Where-Object {
    [int]$_.empowermentSeedFloorRatePerThousand -eq 1
} | ForEach-Object { [string]$_.id })
if ($seedRoutes.Count -ne 9) {
    throw 'Awakening floor distribution must contain exactly nine routes.'
}
foreach ($route in @($routeManifest.routes)) {
    $zone = (Get-Content -LiteralPath (
        Join-Path $questRoot "Data\Zone\$($route.id).json") -Raw |
        ConvertFrom-Json).Object
    $steps = @($zone.Segments[0].ZoneSteps | Where-Object {
        $_.'$type' -ceq 'RogueEssence.LevelGen.ScriptZoneStep, RogueEssence' -and
        $_.Script -ceq 'EotaSpawnEmpowermentSeed'
    })
    $expected = if ([int]$route.empowermentSeedFloorRatePerThousand -eq 1) {
        1
    } else { 0 }
    if ($steps.Count -ne $expected -or
        ($expected -eq 1 -and (
            $steps[0].ArgTable -notmatch 'RatePerThousand = 1' -or
            $steps[0].ArgTable -notmatch [regex]::Escape(
                'RouteId = "' + [string]$route.id + '"')))) {
        throw "Empowerment Seed floor hook is invalid for '$($route.id)'."
    }
}
$mapgen = Get-Content -LiteralPath (
    Join-Path $scriptRoot 'event_mapgen.lua') -Raw
foreach ($needle in @(
        'RogueElements.ReRandom', 'random:Next(1000)',
        'floor >= regular_floors', 'EotaSpawnEmpowermentSeed',
        'EOTA_AWAKENING_RUNTIME_PROBE', '_DIAG.DevMode == true')) {
    if ($mapgen.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Empowerment Seed map generation is missing '$needle'."
    }
}
if ($mapgen -match 'context\.Rand') {
    throw 'Empowerment Seed selection must not perturb the map generator RNG.'
}
$runtimeSmoke = Join-Path $repoRoot 'tools\Test-AwakeningRuntime.ps1'
$verification = Get-Content -LiteralPath (
    Join-Path $repoRoot 'tools\Invoke-Verification.ps1') -Raw
$automation = Get-Content -LiteralPath (
    Join-Path $scriptRoot 'services\dev_automation\init.lua') -Raw
if (-not (Test-Path -LiteralPath $runtimeSmoke -PathType Leaf) -or
    $verification.IndexOf(
        'Test-AwakeningRuntime.ps1', [StringComparison]::Ordinal) -lt 0 -or
    $automation.IndexOf(
        '[EOTA] awakening_runtime_probe', [StringComparison]::Ordinal) -lt 0) {
    throw 'The live Awakening lifecycle smoke is not wired into verification.'
}
$missions = Get-Content -LiteralPath (
    Join-Path $scriptRoot 'missions.lua') -Raw
foreach ($needle in @(
        'EMPOWERMENT_SEED_REWARD_RATE_PERCENT = 1',
        "item_id = 'seed_empowerment'",
        "reward.ItemId == 'seed_empowerment'",
        'GAME:GivePlayerStorageItem')) {
    if ($missions.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Extreme mission reward handling is missing '$needle'."
    }
}
$shop = Get-Content -LiteralPath (Join-Path $scriptRoot 'shop.lua') -Raw
if ($shop.IndexOf('seed_empowerment', [StringComparison]::Ordinal) -ge 0) {
    throw 'The rare Empowerment Seed must not be sold by a shop.'
}

[pscustomobject]@{
    Forms = $mapping.Count
    Item = 'seed_empowerment'
    Status = 'eota_awakened'
    Passed = $true
}
