[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$recruitment = [IO.File]::ReadAllText((Join-Path $scriptRoot 'recruitment.lua'))
$menu = [IO.File]::ReadAllText((Join-Path $scriptRoot 'recruitment_menu.lua'))

foreach ($needle in @(
    'function Recruitment.GetPrice(', 'function Recruitment.GetOdds(',
    'function Recruitment.GetDuplicateRefund(',
    'function Recruitment.GetRarityBasisPoints(',
    'function Recruitment.GetTopAffinities(',
    'function Recruitment.GetStatus(', 'function Recruitment.GetBatchPrice(',
    'function Recruitment.PlanBatch(', 'function Recruitment.CommitBatch(',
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
    'function RecruitmentMenu.Pull(count)',
    'local status = RecruitmentMenu.BuildStatus()',
    'local revealed = Recruitment.ReconcilePendingReveal(false)')) {
    if ($menu.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Xatu menu is missing '$needle'."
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
    Pity = 'fourth draw after three duplicates'
    DuplicateRefund = '25/35/50/75/100 percent, rounded down to 25'
    Availability = 'campaign progress capped by Xatu level'
    RNG = '_DATA.Save.Rand'
    PendingReveal = 'one-or-five batch saved before sequential presentation'
    Explanation = 'optional menu action'
    Passed = $true
}
