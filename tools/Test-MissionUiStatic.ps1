[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$menuPath = Join-Path $scriptRoot 'mission_board_menu.lua'
$missionsPath = Join-Path $scriptRoot 'missions.lua'
$abyssPath = Join-Path $scriptRoot 'abyss_map.lua'
$servicePath = Join-Path $scriptRoot 'services\mission_menu\init.lua'
$mainPath = Join-Path $scriptRoot 'main.lua'
$attemptPath = Join-Path $scriptRoot 'attempt.lua'
$eventsPath = Join-Path $scriptRoot 'mission_events.lua'
$hubPath = Join-Path $scriptRoot 'ground\eota_echohaven\init.lua'
$iconPath = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Content\Icon\EOTA_Mission_Letter.dir'
$sourcePath = Join-Path $repoRoot 'assets\source\ui\EOTA_Mission_Letter.png'
$strings = @(
    (Join-Path $scriptRoot 'ground\eota_echohaven\strings.resx'),
    (Join-Path $scriptRoot 'ground\eota_echohaven\strings.de.resx'),
    (Join-Path $scriptRoot 'ground\eota_abyss_route\strings.resx'),
    (Join-Path $scriptRoot 'ground\eota_abyss_route\strings.de.resx')
)
$globalStrings = @(
    (Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Strings\strings.resx'),
    (Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Strings\strings.de.resx')
)

foreach ($path in @($menuPath, $missionsPath, $abyssPath, $servicePath,
        $mainPath, $attemptPath, $eventsPath, $hubPath, $iconPath,
        $sourcePath) + $strings + $globalStrings) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Mission UI artifact is missing: $path"
    }
}

$menu = Get-Content -LiteralPath $menuPath -Raw
$missions = Get-Content -LiteralPath $missionsPath -Raw
$abyss = Get-Content -LiteralPath $abyssPath -Raw
$service = Get-Content -LiteralPath $servicePath -Raw
$main = Get-Content -LiteralPath $mainPath -Raw
$attempt = Get-Content -LiteralPath $attemptPath -Raw
$events = Get-Content -LiteralPath $eventsPath -Raw
$hub = Get-Content -LiteralPath $hubPath -Raw
foreach ($marker in @('ScriptableMultiPageMenu(', 'SummaryMenu(',
        'MultiSelectChangedFunction', 'SilentSelect(false)',
        "Kind = 'batch'", 'Mission_Menu_Page_Hint',
        "'EOTA_MISSION_ACTIVE_MENU'", "mode == 'board'")) {
    if ($menu.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Mission board menu is missing marker: $marker"
    }
}
foreach ($marker in @('function Missions.AcceptMany(ids)',
        'function Missions.ActiveCount(zone_id, meta)',
        'function Missions.ShowAccepted(read_only)',
        'function Missions.SettleCompleted(attempt_sequence, backup)',
        'function Missions.PresentPendingRewards()',
        "if job.Status == 'offered' then offered[#offered + 1] = job end",
        'MissionBoardMenu.Select(', 'Mission_Accept_Many_Confirm')) {
    if ($missions.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Mission transaction flow is missing marker: $marker"
    }
}
foreach ($marker in @("AnimData('EOTA_Mission_Letter', 1)",
        'Missions.ActiveCount(entries[index].Id)',
        "text('Abyss_Active_Missions'")) {
    if ($abyss.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Abyss mission marker is missing marker: $marker"
    }
}
foreach ($marker in @('EngineServiceEvents.AddMenu', 'EOTA_MISSION_LIST',
        'GetChoiceIndexByLabel(RogueEssence.Menu.MenuLabel.MAIN_TEAM)',
        'GAME:QueueLeaderEvent(function() Missions.ShowAccepted(read_only) end)',
        'SettingsTitleMenu.InGame', 'menu:HasPage(SETTINGS_PAGE)',
        "MissionRewardStyle", 'save_preferences_pending',
        "quest_text('MENU_EOTA_MISSION_LIST')")) {
    if ($service.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Mission menu service is missing marker: $marker"
    }
}
if ($service.IndexOf('TASK:BranchCoroutine', [StringComparison]::Ordinal) -ge 0 -or
    $service.IndexOf('open_accepted_pending', [StringComparison]::Ordinal) -ge 0) {
    throw 'Mission list still uses the unsafe update-branch menu path.'
}
if ($main.IndexOf("require 'echoes_of_the_abyss.services.mission_menu'", [StringComparison]::Ordinal) -lt 0) {
    throw 'Mission menu service is not loaded from main.lua.'
}
foreach ($marker in @("envelope.ExitKind = 'mission_return'",
        "envelope.Outcome = 'mission_return'",
        "Missions.SettleCompleted(envelope.Sequence, false)",
        "envelope.Outcome == 'death' or envelope.Outcome == 'abandon'")) {
    if ($attempt.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Mission settlement attempt flow is missing marker: $marker"
    }
}
foreach ($marker in @('DLG_EOTA_MISSION_RETURN_PROMPT',
        'Attempt.RequestMissionReturn()', 'ResultType.Escaped')) {
    if ($events.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Mission return flow is missing marker: $marker"
    }
}
foreach ($marker in @('Missions.SettleCompleted(nil, true)',
        'Missions.PresentPendingRewards()',
        "STRINGS.MapStrings['Noctowl_Office_Board']",
        'if level >= 2 then', 'while true do',
        "require 'echoes_of_the_abyss.mission_preferences'",
        'MissionPreferences.ApplyPost(preferences, UI:ChoiceResult())',
        'MissionPreferences.ApplyThanks(preferences, UI:ChoiceResult())',
        'MissionPreferences.ApplyReward(preferences, UI:ChoiceResult())',
        "Noctowl_Settings_Thanks_Explain", "Noctowl_Settings_Reward_Explain",
        "Noctowl_Settings_Post_Explain", "Noctowl_Settings_Value",
        'MissionPreferences.ThanksIndex(preferences.MissionThanks)',
        'MissionPreferences.RewardIndex(preferences.MissionRewardStyle)',
        "return changed, changed and nil or 'cancelled'",
        "GAME:GroundSave()")) {
    if ($hub.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Echohaven mission flow is missing marker: $marker"
    }
}
if ($hub.IndexOf('if selected == true then', [StringComparison]::Ordinal) -lt 0 -or
    $hub.IndexOf('GAME:GroundSave()', [StringComparison]::Ordinal) -lt 0) {
    throw 'Noctowl mission settings must save only after a helper-confirmed change.'
}
if ($hub.IndexOf('preferences.MissionThanks = not preferences.MissionThanks',
        [StringComparison]::Ordinal) -ge 0 -or
    $hub -match "MissionRewardStyle\s*=\s*preferences\.MissionRewardStyle\s*==\s*'compact'\s*and\s*'original'\s*or\s*'compact'") {
    throw 'Noctowl settings still contain a blind toggle.'
}

$requiredEchohavenKeys = @(
    'Mission_Accept_Many_Confirm', 'Mission_Accepted_Many_Message',
    'Mission_Menu_Title', 'Mission_Menu_List_Entry', 'Mission_Menu_Header',
    'Mission_Menu_Target', 'Mission_Menu_Dungeon', 'Mission_Menu_Floor',
    'Mission_Menu_Class', 'Mission_Menu_Reward',
    'Mission_Menu_Rescue_Points', 'Mission_Menu_Status',
    'Mission_Menu_Status_Offered', 'Mission_Menu_Status_Accepted',
    'Mission_Menu_Status_Completed', 'Mission_Menu_Shoulder_Keys',
    'Mission_Menu_Controls', 'Mission_Menu_Page_Hint',
    'Mission_Active_Title', 'Mission_Active_Empty',
    'Mission_Active_Controls', 'Mission_Completed_Return',
    'Mission_Capacity_Full', 'Mission_Reward_Thanks',
    'Mission_Reward_Compact_Header', 'Mission_Reward_Compact_Total',
    'Noctowl_Settings_Value', 'Noctowl_Settings_Enabled',
    'Noctowl_Settings_Disabled', 'Noctowl_Settings_Post_Explain',
    'Noctowl_Settings_Thanks_Explain', 'Noctowl_Settings_Reward_Explain',
    'Noctowl_Settings_Reward_Detailed', 'Noctowl_Settings_Reward_Compact'
)
foreach ($path in $strings) {
    [xml]$document = Get-Content -LiteralPath $path -Raw
    $names = @($document.root.data | ForEach-Object { [string]$_.name })
    $required = if ($path -like '*eota_abyss_route*') {
        @('Abyss_Active_Missions')
    } else {
        $requiredEchohavenKeys
    }
    foreach ($key in $required) {
        if ($names -cnotcontains $key) {
            throw "Mission UI resource $key is missing from $path"
        }
    }
    if ($path -notlike '*eota_abyss_route*') {
        foreach ($key in @('Noctowl_Settings_Thanks',
                'Noctowl_Settings_Reward')) {
            $value = [string](@($document.root.data |
                Where-Object { [string]$_.name -ceq $key })[0].value)
            if ($value -match '(?i)toggle|umschalten') {
                throw "Mission setting $key is still a blind toggle in $path"
            }
        }
    }
}

$requiredGlobalKeys = @(
    'DLG_EOTA_MISSION_RETURN_PROMPT', 'DLG_EOTA_MISSION_RETURN_NOW',
    'DLG_EOTA_MISSION_CONTINUE', 'MENU_EOTA_MISSION_LIST',
    'MENU_EOTA_SETTINGS_PAGE', 'MENU_EOTA_REWARD_STYLE',
    'MENU_EOTA_REWARD_ORIGINAL', 'MENU_EOTA_REWARD_COMPACT'
)
foreach ($path in $globalStrings) {
    [xml]$document = Get-Content -LiteralPath $path -Raw
    $names = @($document.root.data | ForEach-Object { [string]$_.name })
    foreach ($key in $requiredGlobalKeys) {
        if ($names -cnotcontains $key) {
            throw "Global mission resource $key is missing from $path"
        }
    }
    $expectedRewardValues = if ($path -like '*.de.resx') {
        @(('Ausf' + [char]0x00FC + 'hrlich (einzeln)'),
            'Kompakt (zusammengefasst)')
    } else {
        @('Detailed (separate)', 'Compact (summarized)')
    }
    $actualRewardValues = @(
        [string](@($document.root.data | Where-Object {
            [string]$_.name -ceq 'MENU_EOTA_REWARD_ORIGINAL'
        })[0].value),
        [string](@($document.root.data | Where-Object {
            [string]$_.name -ceq 'MENU_EOTA_REWARD_COMPACT'
        })[0].value)
    )
    if ([string]::Join('|', $actualRewardValues) -cne
        [string]::Join('|', $expectedRewardValues)) {
        throw "Global mission reward labels are unclear in $path"
    }
}

$stream = [IO.File]::OpenRead($iconPath)
$reader = [IO.BinaryReader]::new($stream)
try {
    $pngLength = $reader.ReadInt64()
    if ($pngLength -lt 100 -or $pngLength -gt 4096) {
        throw 'Mission letter icon contains an invalid PNG length.'
    }
    $png = $reader.ReadBytes([int]$pngLength)
    $signature = [byte[]](137, 80, 78, 71, 13, 10, 26, 10)
    for ($index = 0; $index -lt $signature.Length; $index++) {
        if ($png[$index] -ne $signature[$index]) {
            throw 'Mission letter icon has an invalid PNG signature.'
        }
    }
    $width = $reader.ReadInt32()
    $height = $reader.ReadInt32()
    $directions = $reader.ReadInt32()
    $frames = $reader.ReadInt32()
    if ($width -ne 12 -or $height -ne 12 -or
        $directions -ne 0 -or $frames -ne 1 -or
        $stream.Position -ne $stream.Length) {
        throw 'Mission letter icon has invalid DirSheet metadata.'
    }
}
finally {
    $reader.Dispose()
}

[pscustomobject]@{
    MissionMenu = $true
    BatchAcceptance = $true
    AbyssLetter = $true
    MainMenuService = $true
    Locales = 2
    Passed = $true
}
