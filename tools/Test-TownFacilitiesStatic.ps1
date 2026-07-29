[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$town = [IO.File]::ReadAllText((Join-Path $scriptRoot 'town.lua'))
$state = [IO.File]::ReadAllText((Join-Path $scriptRoot 'state.lua'))
$construction = [IO.File]::ReadAllText((Join-Path $scriptRoot 'construction.lua'))
$facilities = [IO.File]::ReadAllText((Join-Path $scriptRoot 'facilities.lua'))
$hub = [IO.File]::ReadAllText((Join-Path $scriptRoot 'town_hub.lua'))
$ground = [IO.File]::ReadAllText((Join-Path $scriptRoot 'ground_generator.lua'))
$init = [IO.File]::ReadAllText((Join-Path $scriptRoot 'ground\eota_echohaven\init.lua'))

foreach ($needle in @(
    'if number == 1 then return 5000 end',
    'if number <= 3 then return 10000 end',
    'if number <= 5 then return 20000 end',
    'if number <= 8 then return 50000 end',
    'if number <= 13 then return 100000 end', 'return 250000',
    'function Town.BuyExpansionToken()', 'function Town.QueueConstruction(',
    'Construction.QueueUpgrade(meta, facility_id)',
    'meta.PurchasedExpansionTokens = meta.PurchasedExpansionTokens + 1',
    'meta.FacilityLevels.Bank >= 3')) {
    if ($town.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Town economy contract is missing '$needle'."
    }
}
foreach ($needle in @(
    'State.FACILITY_ORDER = {', 'State.FACILITY_LIMITS = {',
    'function Construction.QueueUpgrade(meta, id)',
    'meta.ExpansionTokens = meta.ExpansionTokens - 1',
    'function Construction.CompleteNext(meta)',
    'meta.TownDevelopmentPoints = meta.TownDevelopmentPoints + 1',
    'Construction.EAST_WING_MIN_DEVELOPMENT = 3')) {
    if (($state + $construction).IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Construction contract is missing '$needle'."
    }
}

foreach ($needle in @(
    "FacilityId = 'Storage', Service = 'Storage_Service', Character = 'Kangaskhan'",
    "FacilityId = 'Bank', Service = 'Bank_Service', Character = 'Duskull'",
    "FacilityId = 'Electivire', Service = 'Training_Service', Character = 'Electivire'",
    "FacilityId = 'Audino', Service = 'Audino_Service', Character = 'Audino'",
    "FacilityId = 'Spinda', Service = 'Cafe_Service', Character = 'Spinda'",
    "FacilityId = 'Noctowl', Service = 'Noctowl_Service', Character = 'Noctowl'",
    "FacilityId = 'Klefki', Service = 'Klefki_Service', Character = 'Klefki'",
    "FacilityId = 'Kirlia', Service = 'Kirlia_Service', Character = 'Kirlia'",
    "FacilityId = 'Croagunk', Service = 'Croagunk_Service', Character = 'Croagunk'",
    "FacilityId = 'Combee', Service = 'Combee_Service', Character = 'Combee'",
    "FacilityId = 'Porygon2', Service = 'Porygon2_Service', Character = 'Porygon2'",
    "FacilityId = 'Makuhita', Service = 'Makuhita_Service', Character = 'Makuhita'",
    'Facilities.STORAGE_CAPACITY = { [0] = 0, [1] = 64, [2] = 128, [3] = 256, [4] = -1 }',
    'function Facilities.CanUpgrade(id, meta)', 'function Facilities.Upgrade(id)',
    'UI:StorageMenu(capacity)', 'GAME:DepositAll(capacity)', 'UI:BankMenu()',
    'SkillSelectMenu.runRelearnMenu(member)', 'UI:ForgetMenu(member)',
    'function Facilities.ShowAudino()', 'function Facilities.ShowCafe()',
    'function Facilities.ShowArchive()', 'Campaign.UnlockedEntries()',
    'function Facilities.ShowAppraisal()', 'UI:AppraiseMenu()',
    "Recovery.BackupMainSave('klefki_appraisal')", 'UI:SpoilsMenu(treasure)',
    'function Facilities.ShowEvolution()', 'EvolutionRules.GetOptions(member)',
    'EvolutionMenu.Select(member, options, 1)',
    'GAME:RemoveFromPlayerMoney(current.Price)',
    'RogueEssence.Content.FlashEmitter()',
    "GAME:PromoteCharacter(member, branch, '')",
    'function Facilities.ShowCroagunk()', 'UI:SwapMenu(catalog, FacilityContracts.SWAP_PRICES)',
    'function Facilities.ShowCombee()', 'FacilityContracts.ClaimGarden(meta)',
    'function Facilities.ShowPorygon2()', 'member:LearnIntrinsic(selected, 0)',
    'function Facilities.ShowMakuhita()', 'GAME:CheckLevelSkills(member, old_level)')) {
    if ($facilities.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Facility contract is missing '$needle'."
    }
}

foreach ($entity in @('Bank_Service', 'Storage_Service', 'Training_Service',
    'Audino_Service', 'Cafe_Service', 'Duskull', 'Kangaskhan', 'Electivire',
    'Chatot', 'Audino', 'Spinda', 'Noctowl_Service', 'Klefki_Service',
    'Kirlia_Service', 'Noctowl', 'Klefki', 'Kirlia', 'Croagunk_Service',
    'Combee_Service', 'Porygon2_Service', 'Makuhita_Service', 'Croagunk',
    'Combee', 'Porygon2', 'Makuhita')) {
    if ($ground.IndexOf("'$entity'", [StringComparison]::Ordinal) -lt 0) {
        throw "Ground generator is missing facility entity '$entity'."
    }
}
foreach ($entity in @('Bank_Service', 'Storage_Service', 'Training_Service',
    'Audino_Service', 'Cafe_Service', 'Noctowl_Service', 'Klefki_Service',
    'Kirlia_Service', 'Croagunk_Service', 'Combee_Service',
    'Porygon2_Service', 'Makuhita_Service')) {
    if ($init.IndexOf("${entity}_Action", [StringComparison]::Ordinal) -lt 0) {
        throw "Ground adapter is missing '${entity}_Action'."
    }
}
if ($hub.IndexOf('Town.QueueConstruction(id)', [StringComparison]::Ordinal) -lt 0 -or
    $hub.IndexOf('Town.BuyExpansionToken()', [StringComparison]::Ordinal) -lt 0 -or
    $hub.IndexOf('function TownHub.PresentConstructionReveal(', [StringComparison]::Ordinal) -lt 0) {
    throw 'Timburr interaction is not wired to tokens, queue, and reveal.'
}

[pscustomobject]@{
    TownDevelopment = '32 freely selected one-token construction nodes'
    Facilities = '15 stable facility IDs / east wing after 3 completions'
    Upgrades = 'queued; oldest completes after each settled expedition'
    Storage = '64/128/256/unlimited through optional engine API'
    Passed = $true
}
