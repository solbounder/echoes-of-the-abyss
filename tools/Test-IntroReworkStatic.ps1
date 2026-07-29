[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$hubRoot = Join-Path $scriptRoot 'ground\eota_echohaven'
$clearingRoot = Join-Path $scriptRoot 'ground\eota_intro_clearing'
$globalRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Strings'
$introPath = Join-Path $scriptRoot 'intro.lua'
$storyScenePath = Join-Path $scriptRoot 'story_scene.lua'
$scenePath = Join-Path $scriptRoot 'story_scenes.lua'
$storyStatePath = Join-Path $scriptRoot 'story_state.lua'
$storyPath = Join-Path $scriptRoot 'story.lua'
$statePath = Join-Path $scriptRoot 'state.lua'
$exportPath = Join-Path $scriptRoot 'export.lua'
$townHubPath = Join-Path $scriptRoot 'town_hub.lua'
$catalogPath = Join-Path $scriptRoot 'recruitment_catalog.lua'
$groundInitPath = Join-Path $hubRoot 'init.lua'
$clearingInitPath = Join-Path $clearingRoot 'init.lua'
$groundPath = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'
$zoneIndexPath = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Zone\index.idx'
$housePath = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Ground\eota_team_house.rsground'
$sourceImageRoot = Join-Path $root 'assets\source\intro'
$backgroundRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Content\BG'

[xml]$hubDe = Get-Content -Raw -LiteralPath (Join-Path $hubRoot 'strings.de.resx')
[xml]$hubEn = Get-Content -Raw -LiteralPath (Join-Path $hubRoot 'strings.resx')
[xml]$clearingDe = Get-Content -Raw -LiteralPath (Join-Path $clearingRoot 'strings.de.resx')
[xml]$clearingEn = Get-Content -Raw -LiteralPath (Join-Path $clearingRoot 'strings.resx')
[xml]$globalDe = Get-Content -Raw -LiteralPath (Join-Path $globalRoot 'strings.de.resx')
[xml]$globalEn = Get-Content -Raw -LiteralPath (Join-Path $globalRoot 'strings.resx')

function Get-Parameters([string]$Value) {
    return @([regex]::Matches($Value, '\{[0-9]+(?::[^}]*)?\}') |
        ForEach-Object Value | Sort-Object -Unique)
}

function Assert-ResourceSet($German, $English, [string]$Pattern,
        [int]$Expected, [string]$Label) {
    $de = @($German.root.data | Where-Object { $_.name -match $Pattern })
    $en = @($English.root.data | Where-Object { $_.name -match $Pattern })
    if ($de.Count -ne $Expected -or $en.Count -ne $Expected -or
        (Compare-Object @($de.name | Sort-Object) @($en.name | Sort-Object)).Count -ne 0) {
        throw "$Label resources are not exactly paired in DE and EN."
    }
    foreach ($entry in $de) {
        $other = $en | Where-Object name -ceq $entry.name | Select-Object -First 1
        $deValue = [string]$entry.value
        $enValue = [string]$other.value
        $characters = @($deValue.ToCharArray() + $enValue.ToCharArray())
        $unsupported = @($characters | Where-Object {
            [int]$_ -eq 45 -or [int]$_ -eq 8208 -or [int]$_ -eq 8209 -or
            [int]$_ -eq 8210 -or [int]$_ -eq 8211 -or [int]$_ -eq 8212 -or
            [int]$_ -eq 8213 -or
            [char]::IsSurrogate($_)
        })
        if ([string]::IsNullOrWhiteSpace($deValue) -or
            [string]::IsNullOrWhiteSpace($enValue) -or
            $unsupported.Count -gt 0) {
            throw "$Label contains an empty value, emoji, or unsupported dash in $($entry.name)."
        }
        if ((Compare-Object @(Get-Parameters $deValue) @(Get-Parameters $enValue)).Count -ne 0) {
            throw "$Label format parameters differ for $($entry.name)."
        }
    }
    return $de.Count
}

$hubCount = Assert-ResourceSet $hubDe $hubEn '^Intro_' 38 'Hub intro'
$clearingCount = Assert-ResourceSet $clearingDe $clearingEn '^Intro_' 18 'Clearing intro'
$s1bCount = Assert-ResourceSet $globalDe $globalEn '^EOTA_STORY_S1B_[0-9]{3}$' 5 'S1b'
$s1bMemoryCount = Assert-ResourceSet $globalDe $globalEn '^EOTA_STORY_MEMORY_S1$' 1 'S1b memory title'
$guideCount = Assert-ResourceSet $globalDe $globalEn '^EOTA_CELEBI_GUIDE_' 15 'Celebi guide'
$duskCount = Assert-ResourceSet $globalDe $globalEn '^EOTA_DUSKNOIR_AMBIENT_' 20 'Dusknoir ambient'

$intro = Get-Content -Raw -LiteralPath $introPath
$storyScene = Get-Content -Raw -LiteralPath $storyScenePath
$scenes = Get-Content -Raw -LiteralPath $scenePath
$storyState = Get-Content -Raw -LiteralPath $storyStatePath
$story = Get-Content -Raw -LiteralPath $storyPath
$state = Get-Content -Raw -LiteralPath $statePath
$export = Get-Content -Raw -LiteralPath $exportPath
$townHub = Get-Content -Raw -LiteralPath $townHubPath
$catalog = Get-Content -Raw -LiteralPath $catalogPath
$groundInit = Get-Content -Raw -LiteralPath $groundInitPath
$clearingInit = Get-Content -Raw -LiteralPath $clearingInitPath
$zoneIndex = Get-Content -Raw -LiteralPath $zoneIndexPath

$s0Start = $intro.IndexOf('local function run_s0', [StringComparison]::Ordinal)
$prologueMusic = $intro.IndexOf("SOUND:PlayBGM('Luminous Spring.ogg', true)", [StringComparison]::Ordinal)
$townMusic = $intro.IndexOf("SOUND:PlayBGM('Base Town.ogg', true)", [StringComparison]::Ordinal)

if ($intro.IndexOf('select_initial_starter', [StringComparison]::Ordinal) -gt
        $intro.IndexOf('choose_intro_mode', [StringComparison]::Ordinal) -or
    $intro -notmatch 'DIALOGUE_BOXES = #Intro\.KEYS \+ 1' -or
    $intro -notmatch 'local FASTEST_TEXT_SPEED = 3\.0' -or
    $intro -notmatch 'function Intro\.EnterHub\(source\)\s+ensure_fastest_text_speed\(\)' -or
    $intro -notmatch '_DIAG\.CurSettings\.TextSpeed = FASTEST_TEXT_SPEED' -or
    $intro -notmatch 'MovedNPCsThisProcess = motion_actor_count\(motion\)' -or
    $intro -notmatch 'WalkedRoutesThisProcess = motion_route_count\(motion\)' -or
    $intro -match 'restore_checkpoint_motion_proof' -or
    $intro -notmatch 'actor\.Position\.X == x and actor\.Position\.Y == y' -or
    $intro -notmatch 'IntroState\.RecordArrivalMotion\(arrival_signature\)' -or
    $intro -notmatch 'ArrivalMotionSignature = intro\.arrival_motion_signature' -or
    $intro -notmatch "defer_bgm\('Base Town\.ogg'\)" -or
    $intro -notmatch 'function Intro\.ConsumeDeferredBGM\(\)' -or
    $intro -notmatch 'function Intro\.ResolveAutomatedLegacyTeamNameOnLoad\(\)' -or
    $intro -notmatch 'function Intro\.SetReplayVerifier\(verifier\)' -or
    $groundInit -notmatch 'if Intro\.ConsumeDeferredBGM\(\) then return end' -or
    $groundInit -notmatch 'Intro\.ResolveAutomatedLegacyTeamNameOnLoad\(\)' -or
    $groundInit -notmatch 'Intro\.SetReplayVerifier\(run_intro_replay_probe\)' -or
    $intro -notmatch "CharSetAnim\(CH\('PLAYER'\), 'Sleep', true\)" -or
    [regex]::Matches($intro, 'GROUND:MoveToPosition').Count -lt 4 -or
    $intro -notmatch 'Backgrounds = 3' -or
    $intro -notmatch 'MusicPhases = 2' -or
    $intro -notmatch 'CrowdActors = crowd_actors' -or
    $intro -notmatch 'AnonymousBoxes = 1' -or
    $intro -notmatch 'DusknoirBoxes = 10' -or
    $intro -notmatch 'WaitShowBG\(Intro\.eota_intro_backgrounds\[index\], 1, 24\)' -or
    [regex]::Matches($intro, 'UI:WaitShowBG').Count -ne 1 -or
    [regex]::Matches($intro, 'UI:WaitHideBG').Count -ne 1 -or
    $intro -notmatch 'for index = 1, 3 do' -or
    $intro -notmatch "PlayBGM\('Luminous Spring\.ogg', true\)" -or
    $intro -notmatch "PlayBGM\('Base Town\.ogg', true\)" -or
    $intro -match "PlayBGM\('Wind\.ogg', true\)" -or
    $s0Start -lt 0 -or $prologueMusic -lt 0 -or $townMusic -lt 0 -or
    $intro -notmatch "local function start_with_black_and_silence\(\)[\s\S]*PlayBGM\('', true\)[\s\S]*FadeOut\(false, 1\)" -or
    $intro -notmatch "EnterGroundMap\(CLEARING_MAP, CLEARING_ENTRY, true\)" -or
    $intro -notmatch "IntroState\.Transition\('field_scene', 'city_arrival'\)" -or
    $intro -notmatch "UI:NameMenu\(STRINGS:FormatKey\('INPUT_TEAM_TITLE'\), ''\)" -or
    $intro -notmatch 'GAME:SetTeamName\(name\)' -or
    $intro -match 'GAME:GetTeamName\(' -or
    $intro -notmatch "tostring\(team\.Name or ''\)" -or
    $intro -notmatch "register_team_name\(true\)" -or
    $intro -notmatch "IntroState\.Transition\('team_registration', 'city_after_registration'\)" -or
    $intro -notmatch 'function Intro\.HubGameLoadNeedsDeferral\(' -or
    $intro -notmatch 'function Intro\.DeferHubGameLoad\(' -or
    $clearingInit -notmatch 'function eota_intro_clearing\.GameLoad\(map\)' -or
    $clearingInit -notmatch 'function eota_intro_clearing\.Update\(map, time\)' -or
    $zoneIndex -notmatch '"eota_intro_clearing"' -or
    $intro -notmatch "show_key\('anonymous', nil, Intro\.SEQUENCE_KEYS\.D\[1\]" -or
    $intro -notmatch "SOUND:FadeOutBGM\(12\)[\s\S]*GAME:WaitFrames\(12\)[\s\S]*SOUND:StopBGM\(\)[\s\S]*show_key\('anonymous', nil, Intro\.SEQUENCE_KEYS\.D\[1\]\)[\s\S]*GROUND:Unhide\('Dusknoir'\)[\s\S]*move_on_route\(motion, 'eota_intro_route_dusknoir_entry', 'Dusknoir'" -or
    $intro -notmatch 'local CITY_STAGE = \{[\s\S]*Xatu = [\s\S]*Chatot = [\s\S]*Timburr = ' -or
    $storyScene -notmatch 'function StoryScene\.Finalize\(context, options\)' -or
    $storyScene -notmatch 'if not options\.KeepFaded then GAME:FadeIn\(1\) end' -or
    $intro -notmatch 'function Intro\.Replay\(' -or
    $townHub -notmatch 'memory == 1 then Intro\.Replay\(auto_dismiss == true\)' -or
    $townHub -notmatch 'return TownHub\.HandleXatuChoice\(UI:ChoiceResult\(\)\)' -or
    $townHub -notmatch 'choice == 6 then\s+return show_xatu_memories' -or
    $groundInit -notmatch "EOTA_INTRO_REPLAY_PROBE" -or
    $groundInit -notmatch "TownHub\.HandleXatuChoice\(6, 1, true\)" -or
    $groundInit -notmatch 'flags=true economy=true unlocks=true positions=true') {
    throw 'The starter, S0 staging, or Xatu replay contract is incomplete.'
}
$motionStart = $intro.IndexOf('local function move_on_route', [StringComparison]::Ordinal)
$motionEnd = $intro.IndexOf('local function restore_normal_stage', [StringComparison]::Ordinal)
$motionBlock = $intro.Substring($motionStart, $motionEnd - $motionStart)
if ($motionStart -lt 0 -or $motionEnd -le $motionStart -or
    [regex]::Matches($motionBlock, 'TASK:BranchCoroutine').Count -lt 3 -or
    [regex]::Matches($motionBlock, 'TASK:JoinCoroutines').Count -lt 1 -or
    $motionBlock -match 'CharAnimateTurn' -or
    $motionBlock -notmatch "show_key\('celebi', 'Happy', Intro\.SEQUENCE_KEYS\.C\[1\]\)[\s\S]*BranchCoroutine" -or
    $motionBlock -notmatch "walk_actor_path\(proof, 'eota_intro_route_marketplace', 'Celebi'" -or
    $motionBlock -notmatch "local player_walk = TASK:BranchCoroutine\(function\(\)\s+GAME:WaitFrames\(20\)[\s\S]*walk_actor_path\(proof, 'eota_intro_route_marketplace', 'PLAYER'" -or
    [regex]::Matches($motionBlock, '\{ X = entry\.X, Y = entry\.Y \}').Count -ne 2 -or
    [regex]::Matches($motionBlock, '\{ X = entry\.X, Y = 400 \}').Count -ne 2 -or
    [regex]::Matches($motionBlock, '\{ X = 200, Y = market\.Y \}').Count -ne 2 -or
    [regex]::Matches($motionBlock, '\{ X = market\.X, Y = market\.Y \}').Count -ne 2 -or
    $motionBlock -notmatch "walk_actor_path\(proof, 'eota_intro_route_marketplace', 'Timburr'" -or
    $intro -notmatch "move_on_route\(motion, 'eota_intro_route_dusknoir_entry', 'Dusknoir'" -or
    $intro -notmatch 'local CITY_CROWD = \{[\s\S]*PLAYER[\s\S]*Celebi[\s\S]*Timburr[\s\S]*Kecleon[\s\S]*Bidoof[\s\S]*Xatu[\s\S]*Chatot' -or
    $intro -notmatch 'local function turn_actor_to\(actor, target\)[\s\S]*CharTurnToCharAnimated' -or
    $intro -notmatch 'local function focus_crowd_on\(speaker_name, include_dusknoir\)[\s\S]*turn_actor_to\(actor, target\)' -or
    [regex]::Matches($intro, "focus_crowd_on\('").Count -ne 14 -or
    $intro -notmatch "move_on_route\(motion, 'eota_intro_route_dusknoir_entry', 'Dusknoir'[\s\S]*focus_crowd_on\('Dusknoir', true\)" -or
    $intro -notmatch "focus_crowd_on\('Celebi', true\)[\s\S]*Intro\.SEQUENCE_KEYS\.D\[12\]" -or
    $intro -notmatch 'GROUND:MoveToPosition\(celebi, 240, 144, true, 2\)[\s\S]*GROUND:MoveToPosition\(celebi, 240, 176, true, 2\)[\s\S]*GROUND:MoveToPosition\(celebi, 224, 176, true, 2\)' -or
    $intro -notmatch "walk_actor_path\(proof, 'eota_intro_route_clearing_exit',[\s\S]*'eota_intro_celebi', CLEARING_EXIT_CELEBI\)" -or
    $intro -notmatch "GAME:WaitFrames\(20\)[\s\S]*walk_actor_path\(proof, 'eota_intro_route_clearing_exit',[\s\S]*'PLAYER', CLEARING_EXIT_PLAYER\)" -or
    $intro -notmatch 'celebi\.Position\.X == 224 and celebi\.Position\.Y == 80[\s\S]*player\.Position\.X == 224 and player\.Position\.Y == 96') {
    throw 'The city routes, smooth turns, moving crowd, or top clearing exit route are not implemented.'
}
$bidoofDe = $hubDe.root.data | Where-Object name -ceq 'Intro_S0_C_009' |
    Select-Object -First 1
$bidoofEn = $hubEn.root.data | Where-Object name -ceq 'Intro_S0_C_009' |
    Select-Object -First 1
if ([string]$bidoofDe.value -notmatch 'Team \{0\}' -or
    [string]$bidoofEn.value -notmatch 'Team \{0\}') {
    throw 'Bidoof must address the registered team name in both languages.'
}
$clearingValues = @($clearingDe.root.data | ForEach-Object { [string]$_.value }) -join ' '
if ($clearingValues -match '\b(?:Gilde|Team|ihr|euch|euer|eure)\b') {
    throw 'Celebi addresses a guild before Chatot has created the team.'
}
foreach ($marker in @(
    'eota_intro_celebi_post', 'eota_intro_dusknoir_post',
    'eota_intro_route_city_entry', 'eota_intro_route_marketplace',
    'eota_intro_route_dusknoir_entry')) {
    if ($intro.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Missing provisional staging marker $marker."
    }
}
$groundMap = (Get-Content -Raw -LiteralPath $groundPath | ConvertFrom-Json).Object
$returnMarker = @($groundMap.Entities[0].Markers |
    Where-Object EntName -ceq 'entrance' | Select-Object -First 1)
if ($returnMarker.Count -ne 1 -or $returnMarker[0].Collider.X -ne 408 -or
    $returnMarker[0].Collider.Y -ne 351 -or
    $intro -notmatch 'eota_intro_route_city_entry = \{ X = 160, Y = 576 \}' -or
    $intro -notmatch 'eota_intro_route_marketplace = \{ X = 408, Y = 368 \}') {
    throw 'The left forest entry and marketplace staging no longer align with the real map and return marker.'
}
function Assert-PassableIntroPoint([int]$X, [int]$Y) {
    $cellX = [int]($X / 8)
    $cellY = [int]($Y / 8)
    foreach ($dx in 0..1) {
        foreach ($dy in 0..1) {
            if ([int]$groundMap.obstacles[$cellX + $dx][$cellY + $dy].Tags -ne 0) {
                throw "Intro route point $X,$Y intersects Echohaven collision."
            }
        }
    }
}
foreach ($point in @(
    @(32,576), @(64,576), @(96,576), @(160,576),
    @(160,400), @(200,368),
    @(384,368), @(408,368), @(384,400), @(432,400),
    @(408,320), @(456,336), @(344,336), @(360,336), @(360,384),
    @(456,384), @(576,352), @(480,352))) {
    Assert-PassableIntroPoint $point[0] $point[1]
}
if ($scenes -match "Id = '(?:outline_o2|scene_s2)'" -or
    $townHub -match "Id = 'scene_s2'" -or
    $storyState -notmatch "'scene_s1', 'outline_o2', 'scene_s2'") {
    throw 'Legacy O2 and S2 must be inaccessible while their save IDs remain recognized.'
}
if ($scenes -notmatch "show_cast\('EOTA_STORY_S1B'" -or
    $scenes -notmatch "\{ 'dusknoir', 'dusknoir', 'dusknoir', 'dusknoir', 'celebi' \}" -or
    $scenes -notmatch 'IntroState\.MarkS1b\(\)' -or
    $story -notmatch '\% 4\) \+ 1' -or
    $story -notmatch 'Campaign\.DeepestUnlockedIncomplete\(\)') {
    throw 'S1b, Dusknoir rotation, or Celebi target selection is not wired.'
}
if (($intro + $scenes) -match '(GiveItem|AddMoney|AddExp|ExpansionTokens\s*=|TownDevelopmentPoints\s*=|ApplyBossVictory)') {
    throw 'An intro scoped scene contains a forbidden gameplay reward mutation.'
}
if ($catalog -notmatch "Id = 'celebi'.*Recruitable = false" -or
    $catalog -notmatch 'Count = 906' -or
    $catalog -notmatch 'RecruitableCount = 905') {
    throw 'Celebi recruitment exclusion or catalog counts changed.'
}
foreach ($field in @('introSeen','introSkipped','sceneS0','sceneS1b','celebiStage','flowPhase')) {
    if ($export.IndexOf('"' + $field + '"', [StringComparison]::Ordinal) -lt 0) {
        throw "Export is missing Intro field $field."
    }
}
if ($state -notmatch 'Meta = new_meta\(false\), Story = StoryState\.New\(\), Intro = IntroState\.New\(\)' -or
    $state -notmatch "BackupMainSave\('migrate_intro_v2'\)") {
    throw 'Reset or legacy migration does not own the Intro envelope.'
}

$assetContract = @(
    @{ Id = '01'; SourceHash = '01270219E1C6227A6056D1C43352CFF4B970B747807764179BC860F33902166D'; DirHash = '97009F6C0A1F1B0421BB7A136B78941A6165DD8306044AF53D2F6207D22CD341' },
    @{ Id = '02'; SourceHash = '46DFDB56D361FBAD6CC76ADA8296EEB1E2596CD1A532DD2A93DF0BD5856B2A34'; DirHash = 'F652EDF8C0EC9D6F1976D0387BF739E80BAD47B69FF715068B6AA90787AD1A5F' },
    @{ Id = '03'; SourceHash = '0B3588CFD30A0DD1235427D72703953D4A7C43A0758C097B7B4B549F96AE3310'; DirHash = '5ECBAEF8FFB39358A1FD1691EA329E464F33D423779E298C46D98059897E577B' }
)
Add-Type -AssemblyName System.Drawing
foreach ($asset in $assetContract) {
    $source = Join-Path $sourceImageRoot "eota_intro_abyss_$($asset.Id).png"
    $compiled = Join-Path $backgroundRoot "eota_intro_abyss_$($asset.Id).dir"
    if (-not (Test-Path -LiteralPath $source) -or
        -not (Test-Path -LiteralPath $compiled) -or
        (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -cne $asset.SourceHash -or
        (Get-FileHash -LiteralPath $compiled -Algorithm SHA256).Hash -cne $asset.DirHash -or
        (Get-Item -LiteralPath $compiled).Length -lt 100000) {
        throw "Intro background asset $($asset.Id) is missing or changed."
    }
    $image = [Drawing.Image]::FromFile($source)
    try {
        if ($image.Width -ne 320 -or $image.Height -ne 240) {
            throw "Intro source image $($asset.Id) is not 320x240."
        }
    } finally {
        $image.Dispose()
    }
}

$house = Get-Content -Raw -LiteralPath $housePath
if ($house -notmatch '"DefaultText":"Celebi''s Team House"' -or
    $house -notmatch '"de":"Celebis Teamhaus"') {
    throw 'The team house is not identified as Celebi owned in both languages.'
}

$groundHash = (Get-FileHash -LiteralPath $groundPath -Algorithm SHA256).Hash
if ($groundHash -cne '5E144FA7212C859D5B03B44DD5B6FC4A50A731F06B4B052C50F397536E041A48') {
    throw 'The protected Echohaven ground asset differs from the reviewed editor import.'
}
$groundImporter = Get-Content -Raw -LiteralPath (Join-Path $root `
    'tests\Eota.GroundImportSmoke\Program.cs')
if ($groundImporter -notmatch 'synchronized \{anchor\.Name\} collider to editor position' -or
    $groundImporter -notmatch 'X: 119, Y: 639, Direction: 5' -or
    $groundImporter -notmatch 'X: 368, Y: 281, Direction: 0') {
    throw 'The editor import no longer preserves the reviewed Celebi and Dusknoir positions.'
}

[pscustomobject]@{
    IntroResourcesPerLanguage = $hubCount
    ClearingIntroResourcesPerLanguage = $clearingCount
    S1bBoxesPerLanguage = $s1bCount
    S1bMemoryTitlesPerLanguage = $s1bMemoryCount
    CelebiGuideLinesPerLanguage = $guideCount
    DusknoirLinesPerLanguage = $duskCount
    IntroBackgrounds = $assetContract.Count
    UnsupportedDashes = 0
    Emojis = 0
    GroundAssetChanged = $false
    Passed = $true
}
