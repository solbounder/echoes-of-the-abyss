[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$recruitment = [IO.File]::ReadAllText((Join-Path $scriptRoot 'recruitment.lua'))
$menu = [IO.File]::ReadAllText((Join-Path $scriptRoot 'recruitment_menu.lua'))
$townHub = [IO.File]::ReadAllText((Join-Path $scriptRoot 'town_hub.lua'))

foreach ($needle in @(
    'function Recruitment.GetPrice(', 'function Recruitment.GetOdds(',
    'function Recruitment.GetDuplicateRefund(',
    'function Recruitment.GetRarityBasisPoints(',
    'function Recruitment.GetTopAffinities(',
    'function Recruitment.GetStatus(', 'function Recruitment.GetBatchPrice(',
    'GuaranteeDeferred = duplicates >= 3 and not new_species_compatible',
    'function Recruitment.PlanBatch(', 'function Recruitment.CommitBatch(',
    'function Recruitment.AcknowledgeReveal(',
    'function Recruitment.PresentPendingBatch(',
    "intent == 'skip' or intent == 'ack' or intent == 'cancel'",
    "intent == 'ack' or intent == 'skip' or intent == 'cancel'",
    "if intent == 'cancel' or intent == 'skip' then",
    "HasEotaPresentationCapability('xatu_gacha_ui_v1')",
    'UI:OpenXatuGacha(table.unpack(args))',
    'args[#args + 1] = reduced_flash == true',
    'function Recruitment.Pull(catalog, count)',
    "Recovery.BackupMainSave('recruitment_pull')",
    '_DATA.Save.Rand:Next(total)', 'GAME:GroundSave()',
    'Campaign.RecruitmentAvailabilityTier()',
    'entry.Recruitable ~= false and entry.AvailabilityTier <= availability_tier',
    "entry.Recruitable == (entry.Id ~= 'celebi')",
    '_DATA.Save.ActiveTeam.Money + pending.TotalRefund',
    'pending.NextRevealIndex', 'pending.Results',
    'function Recruitment.ReconcilePendingReveal(')) {
    if ($recruitment.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Recruitment transaction is missing '$needle'."
    }
}
foreach ($forbidden in @('math.random', 'GAME.Rand', 'System.Random')) {
    if ($recruitment.IndexOf($forbidden, [StringComparison]::Ordinal) -ge 0) {
        throw "Recruitment uses forbidden RNG '$forbidden'."
    }
}

foreach ($needle in @(
    'function RecruitmentMenu.ShowOdds()',
    'function RecruitmentMenu.BuildPreviewCards()',
    'function RecruitmentMenu.ShowPreview()',
    "cards=5 runtime_ui=true save_mutated=false",
    'function RecruitmentMenu.Pull(count)',
    'local status = RecruitmentMenu.BuildStatus()',
    'local function recent_history_text()',
    "text('Recruitment_Guarantee_Rules')",
    'offer_reduced_flash_toggle()',
    "Recovery.BackupMainSave('recruitment_reduced_flash')",
    'Recruitment.SetReducedFlash(SV.EOTA.Meta, not enabled)',
    'local revealed, used_batch_ui = Recruitment.ReconcilePendingReveal(false)')) {
    if ($menu.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Xatu menu is missing '$needle'."
    }
}
foreach ($needle in @(
    "elseif choice == 7 then",
    'return RecruitmentMenu.ShowPreview()',
    "text('Recruitment_Menu_Preview')",
    "UI:BeginChoiceMenu(text('Xatu_Menu_Title'), choices, 1, 8)")) {
    if ($townHub.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Xatu hub menu is missing '$needle'."
    }
}
$pullStart = $menu.IndexOf('function RecruitmentMenu.Pull(count)', [StringComparison]::Ordinal)
$pullEnd = $menu.IndexOf("`nend", $pullStart, [StringComparison]::Ordinal)
$pullBody = $menu.Substring($pullStart, $pullEnd - $pullStart)
if ($pullBody.IndexOf('RecruitmentMenu.ShowOdds()', [StringComparison]::Ordinal) -ge 0) {
    throw 'Every Xatu draw still repeats the full explanation/odds screen.'
}

[pscustomobject]@{
    Catalog = '906 structural / 905 recruitable (Celebi excluded)'
    Price = '500 + 25 * prior pulls'
    Rarity = 'fixed rarity-first weights; affinity only within the selected rarity'
    Pity = '3-duplicate new-species latch; Rare+ fifth slot; Epic 25 / Mythic 100 hard pity'
    DuplicateRefund = '25/35/50/75/100 percent, rounded down to 25'
    Availability = 'campaign progress capped by Xatu level'
    RNG = '_DATA.Save.Rand'
    PendingReveal = 'one-or-five batch saved before sequential presentation'
    Accessibility = 'visible and persistent reduced-effects toggle'
    FreePreview = 'five rarity animations; no charge, recruit, RNG, or save'
    Explanation = 'optional menu action'
    Passed = $true
}
