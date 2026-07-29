[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$questRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'
$skillRoot = Join-Path $questRoot 'Data\Skill'
$facilities = [IO.File]::ReadAllText((Join-Path $questRoot 'Data\Script\echoes_of_the_abyss\facilities.lua'))
$index = (Get-Content -LiteralPath (Join-Path $skillRoot 'index.idx') -Raw | ConvertFrom-Json).Object

$legacy = @('skill_break_strike', 'skill_echo_beam', 'skill_life_pulse')
foreach ($id in $legacy) {
    if ($null -ne $index.$id -or (Test-Path -LiteralPath (Join-Path $skillRoot "$id.json")) -or
        $facilities.IndexOf($id, [StringComparison]::Ordinal) -ge 0) {
        throw "Retired reward skill remains reachable: $id"
    }
}
foreach ($needle in @(
    'SkillSelectMenu.runRelearnMenu(member)', 'COMMON.LearnMoveFlow(member, move',
    'UI:ForgetMenu(member)', "Recovery.BackupMainSave('training_relearn')",
    "Recovery.BackupMainSave('training_forget')")) {
    if ($facilities.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Regular Electivire training is missing '$needle'."
    }
}
foreach ($forbidden in @('teach_custom_technique', 'Training_Custom_Menu',
    'training_custom_move')) {
    if ($facilities.IndexOf($forbidden, [StringComparison]::Ordinal) -ge 0) {
        throw "Electivire still contains retired custom flow '$forbidden'."
    }
}

[pscustomobject]@{
    CustomSkills = 0
    Source = 'regular PMDO recall/forget only'
    DungeonRewards = $false
    Passed = $true
}
