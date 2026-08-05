[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot `
    'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$recruitment = [IO.File]::ReadAllText((Join-Path $scriptRoot 'recruitment.lua'))
$menu = [IO.File]::ReadAllText((Join-Path $scriptRoot 'recruitment_menu.lua'))
$ritual = [IO.File]::ReadAllText((Join-Path $scriptRoot 'ritual.lua'))
$townHub = [IO.File]::ReadAllText((Join-Path $scriptRoot 'town_hub.lua'))
$hubInit = [IO.File]::ReadAllText((Join-Path $scriptRoot `
    'ground\eota_echohaven\init.lua'))

foreach ($needle in @(
    'DrawableCount = 465',
    'urecho = { BaseWeight = 1, DuplicateRefundPercent = 100, Rank = 6 }',
    "urecho = { Shape = 'hexagon', Color = 'prism', Pips = 6 }",
    'entry.Drawable and entry.Recruitable ~= false',
    'function Recruitment.PlanBatch(',
    'function Recruitment.CommitBatch(',
    'function Recruitment.AcknowledgeReveal(',
    "HasEotaPresentationCapability('xatu_resonance_archive_v1')",
    'UI:OpenXatuResonanceArchive(',
    'UI:WaitXatuResonanceArchive()',
    "Recovery.BackupMainSave('recruitment_pull')",
    '_DATA.Save.Rand:Next(total)',
    'GAME:GroundSave()',
    'pending.NextRevealIndex',
    'pending.Results',
    'function Recruitment.ReconcilePendingReveal(')) {
    if (-not $recruitment.Contains($needle)) {
        throw "Recruitment transaction is missing '$needle'."
    }
}
foreach ($forbidden in @(
    'math.random', 'GAME.Rand', 'System.Random',
    'xatu_gacha_ui_v1', 'OpenXatuGacha', 'WaitXatuGacha',
    'PresentPendingBatch', 'AddCard(')) {
    if ($recruitment.Contains($forbidden)) {
        throw "Recruitment contains forbidden legacy marker '$forbidden'."
    }
}

foreach ($needle in @(
    'function RecruitmentMenu.ShowOdds()',
    'Recruitment.OpenArchive(',
    'function RecruitmentMenu.ShowPreview()',
    'return Ritual.BeginPreview(roster[1])',
    'function RecruitmentMenu.Pull(count)',
    'Ritual.Begin(count)',
    "Recovery.BackupMainSave('recruitment_reduced_flash')",
    'Recruitment.SetReducedFlash(SV.EOTA.Meta, not enabled)')) {
    if (-not $menu.Contains($needle)) {
        throw "Xatu menu is missing '$needle'."
    }
}
foreach ($needle in @(
    "elseif choice == 7 then",
    'return RecruitmentMenu.ShowPreview()',
    "text('Recruitment_Menu_Preview')",
    "UI:BeginChoiceMenu(text('Xatu_Menu_Title'), choices, 1, 8)")) {
    if (-not $townHub.Contains($needle)) {
        throw "Xatu hub menu is missing '$needle'."
    }
}
foreach ($needle in @(
    "URECHO_MAP = 'eota_resonance_urecho'",
    "HUB_MUSIC = 'Base Town.ogg'",
    "state.Beat = 'urecho_reignition'",
    'function Ritual.BeginPreview(',
    'function Ritual.RecoverHubLoad(source)',
    'SOUND:PlayBGM(Ritual.HUB_MUSIC, true)',
    'GAME:CutsceneMode(false)',
    "result.Rarity == 'urecho'")) {
    if (-not $ritual.Contains($needle)) {
        throw "Resonance ritual is missing '$needle'."
    }
}
$hubEnter = $hubInit.IndexOf('function eota_echohaven.Enter(map)',
    [StringComparison]::Ordinal)
$hubReturn = $hubInit.IndexOf('Ritual.ConsumeHubReturn()', $hubEnter,
    [StringComparison]::Ordinal)
$hubFade = $hubInit.IndexOf(
    'if intro_result.HandledFade ~= true then GAME:FadeIn(20) end', $hubEnter,
    [StringComparison]::Ordinal)
if ($hubEnter -lt 0 -or $hubReturn -lt $hubEnter -or $hubFade -lt 0 -or
    $hubReturn -gt $hubFade) {
    throw 'Echohaven does not restore the ritual position, music, and input before fading in.'
}
$hubGameLoad = $hubInit.IndexOf('function eota_echohaven.GameLoad(map)',
    [StringComparison]::Ordinal)
$hubEnter = $hubInit.IndexOf('function eota_echohaven.Enter(map)',
    [StringComparison]::Ordinal)
$loadRecovery = $hubInit.IndexOf("Ritual.RecoverHubLoad('GameLoad')",
    $hubGameLoad, [StringComparison]::Ordinal)
if ($hubGameLoad -lt 0 -or $loadRecovery -lt $hubGameLoad -or
    $loadRecovery -gt $hubEnter) {
    throw 'Echohaven GameLoad does not recover controls for an existing locked save.'
}
$deferredRecovery = $hubInit.IndexOf(
    "Ritual.RecoverHubLoad('GameLoadDeferred')", $hubEnter,
    [StringComparison]::Ordinal)
if ($deferredRecovery -lt $hubEnter) {
    throw 'Echohaven deferred GameLoad does not recover controls after the intro.'
}
foreach ($forbidden in @(
    'BuildPreviewCards', 'OpenXatuGacha', 'WaitXatuGacha',
    'xatu_gacha_ui_v1')) {
    if ($menu.Contains($forbidden) -or $ritual.Contains($forbidden)) {
        throw "Active presentation contains legacy card marker '$forbidden'."
    }
}

[pscustomobject]@{
    Catalog = '906 structural / 465 drawable'
    Rarity = '50/25/15/6/3/1 direct rarity-first'
    Pity = 'new species; Rare+ five-call; Epic+ 25; Mythic+ 100'
    Urecho = 'Epic+/Mythic+; 100 percent duplicate refund'
    PendingReveal = 'committed envelope resumes in Chamber'
    Preview = 'six process-local Chamber results'
    Archive = 'presentation-only engine capability'
    Passed = $true
}
