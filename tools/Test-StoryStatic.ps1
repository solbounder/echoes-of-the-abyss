[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$main = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'main.lua')
$service = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'services\run_service\init.lua')
$state = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'story_state.lua')
$story = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'story.lua')
$intro = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'intro.lua')
$storyDialogue = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'story_dialogue.lua')
$storyDirection = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'story_direction.lua')
$storyRuntimeProbe = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'story_runtime_probe.lua')
$registry = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'story_registry.lua')
$scenes = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'story_scenes.lua')
$boss = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'boss.lua')
$eventSingle = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'event_single.lua')
$populationDialogue = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'population_dialogue.lua')
$hubInit = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'ground\eota_echohaven\init.lua')
$townHub = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'town_hub.lua')
$storyReviewLauncherPath = Join-Path $root 'tools\Start-StoryCutsceneReview.ps1'
$storyReviewLauncher = Get-Content -Raw -LiteralPath $storyReviewLauncherPath
$storyDispatchHarness = Get-Content -Raw -LiteralPath (Join-Path $root 'tests\story_dispatch_harness.lua')
$hubDePath = Join-Path $scriptRoot 'ground\eota_echohaven\strings.de.resx'
$hubEnPath = Join-Path $scriptRoot 'ground\eota_echohaven\strings.resx'
$postInit = Get-Content -Raw -LiteralPath (Join-Path $scriptRoot 'ground\eota_post_office\init.lua')
$postDePath = Join-Path $scriptRoot 'ground\eota_post_office\strings.de.resx'
$postEnPath = Join-Path $scriptRoot 'ground\eota_post_office\strings.resx'
$dePath = Join-Path $root 'quest\Echoes_of_the_Abyss\Strings\strings.de.resx'
$enPath = Join-Path $root 'quest\Echoes_of_the_Abyss\Strings\strings.resx'

foreach ($required in @(
    'story_state.lua','story_registry.lua','story_dialogue.lua',
    'story_direction.lua','story_scene.lua','story.lua')) {
    if (-not (Test-Path -LiteralPath (Join-Path $scriptRoot $required))) {
        throw "Missing Story core module $required"
    }
}
if ($main -notmatch "EOTA\.StoryState = require 'echoes_of_the_abyss\.story_state'" -or
    $main -notmatch "EOTA\.Story = require 'echoes_of_the_abyss\.story'") {
    throw 'main.lua does not publish the Story production interface.'
}
if ($service -notmatch 'Story\.Update\(\)') {
    throw 'Run service does not drive Story.Update.'
}
foreach ($name in @('OnHubReady','Update','BeforeExpedition','OnBossMapStart','OnBossVictory','Replay','TalkActor')) {
    if ($story -notmatch "function Story\.$name\(") {
        throw "Story production interface is missing $name"
    }
}
if ([regex]::Matches($state, "'(?:(?:scene_s[1-6])|(?:outline_o(?:2|4|5|6|8|9|10|11|12)))'").Count -ne 15) {
    throw 'Story state does not expose the exact canonical ID/stage contract.'
}
if (($registry + $scenes) -match '(GiveItem|AddMoney|ExpansionTokens|TownDevelopmentPoints|ApplyBossVictory|UnlockDungeon)') {
    throw 'Story registry contains a forbidden mechanical API or state mutation.'
}
if ($scenes -notmatch 'local function focus_cast_on\(speaker, cast\)' -or
    $scenes -notmatch 'StoryDirection\.Focus\(speaker, cast\)' -or
    $storyDirection -notmatch 'function StoryDirection\.Focus\(speaker, cast\)' -or
    $storyDirection -notmatch 'GROUND:CharTurnToCharAnimated\(player, speaker_actor, 4\)' -or
    $storyDirection -notmatch 'GROUND:CharTurnToChar\(observer_actor, speaker_actor\)') {
    throw 'Story attendees no longer turn toward the current speaker.'
}
foreach ($primitive in @('Stage','Focus','Step','Look','Emote','Animate','Pause')) {
    if ($storyDirection -notmatch "function StoryDirection\.$primitive\(") {
        throw "Story direction is missing the $primitive primitive."
    }
}
if ($scenes -notmatch 'local STAGES = \{' -or
    [regex]::Matches($scenes, '^  (?:threshold|fire|council|rebuild|archive|garden) = \{',
        [System.Text.RegularExpressions.RegexOptions]::Multiline).Count -ne 6 -or
    $scenes -notmatch 'StoryDirection\.Stage\(points, definition\.Camera\)' -or
    $storyDirection -notmatch 'character\.CollisionDisabled = true') {
    throw 'Story chapters lost their staged, collision-safe direction contract.'
}
if ($story -notmatch 'StoryScene\.Finalize\(context\)[\s\S]*StoryState\.MarkSeen') {
    throw 'Story completion does not clean up before marking its Seen flag.'
}
if ($boss -notmatch 'state\.TransitionScheduled = true[\s\S]*OnBossVictory' -or
    $story -match '_GAME:EndSegment') {
    throw 'Boss must retain the sole EndSegment continuation authority.'
}
if ($boss -notmatch "OnMapStarts:Add\(RogueElements\.Priority\(0\)" -or
    $boss -notmatch 'map\.Begun == true or tonumber\(map\.MapTurns\) > 0' -or
    $eventSingle -notmatch 'EOTA_StoryBossStart[\s\S]*context\.User ~= nil') {
    throw 'S5 map-start spike lost its priority, resume, or nil-user guard.'
}
[xml]$de = Get-Content -Raw -LiteralPath $dePath
[xml]$en = Get-Content -Raw -LiteralPath $enPath
$storyKeys = @($de.root.data | Where-Object { $_.name -like 'EOTA_STORY_*' })
$englishStoryKeys = @($en.root.data | Where-Object { $_.name -like 'EOTA_STORY_*' })
$celebiGuideKeys = @($de.root.data | Where-Object { $_.name -like 'EOTA_CELEBI_GUIDE_*' })
$englishCelebiGuideKeys = @($en.root.data | Where-Object { $_.name -like 'EOTA_CELEBI_GUIDE_*' })
$celebiClearKeys = @($de.root.data | Where-Object { $_.name -like 'EOTA_CELEBI_CLEAR_*' })
$englishCelebiClearKeys = @($en.root.data | Where-Object { $_.name -like 'EOTA_CELEBI_CLEAR_*' })
$duskAmbientKeys = @($de.root.data | Where-Object { $_.name -like 'EOTA_DUSKNOIR_AMBIENT_*' })
$englishDuskAmbientKeys = @($en.root.data | Where-Object { $_.name -like 'EOTA_DUSKNOIR_AMBIENT_*' })
if ((Compare-Object @($storyKeys.name | Sort-Object) `
        @($englishStoryKeys.name | Sort-Object)).Count -ne 0) {
    throw 'Quest-global DE/EN Story keys are not exactly equal.'
}
if ($celebiGuideKeys.Count -ne 15 -or $englishCelebiGuideKeys.Count -ne 15 -or
    (Compare-Object @($celebiGuideKeys.name | Sort-Object) `
        @($englishCelebiGuideKeys.name | Sort-Object)).Count -ne 0) {
    throw 'Celebi guide resources must provide thirteen targets plus revealed and postgame variants in both languages.'
}
if ($celebiClearKeys.Count -ne 13 -or $englishCelebiClearKeys.Count -ne 13 -or
    (Compare-Object @($celebiClearKeys.name | Sort-Object) `
        @($englishCelebiClearKeys.name | Sort-Object)).Count -ne 0) {
    throw 'Celebi must have one completion reaction per campaign dungeon in both languages.'
}
foreach ($entry in @($celebiGuideKeys + $englishCelebiGuideKeys +
        $celebiClearKeys + $englishCelebiClearKeys)) {
    $value = [string]$entry.value
    $unsupported = @($value.ToCharArray() | Where-Object {
        [int]$_ -eq 45 -or [int]$_ -eq 8211 -or [int]$_ -eq 8212 -or
        [char]::IsSurrogate($_)
    })
    if ([string]::IsNullOrWhiteSpace($value) -or $unsupported.Count -gt 0) {
        throw "Celebi guide text contains an empty value, emoji, or unsupported dash in $($entry.name)."
    }
}
if ($story -notmatch 'Story\.CELEBI_POSTS = \{' -or
    [regex]::Matches($story, 'X = (?:368|416|720|576), Y = (?:281|560|368|576)').Count -ne 4 -or
    $story -notmatch 'Campaign\.CompletedCount\(\)' -or
    $story -notmatch "EOTA_CELEBI_CLEAR_%02d" -or
    $hubInit -notmatch 'Story\.CelebiPost\(\)') {
    throw 'Celebi completion dialogue or rotating post staging is not wired.'
}
if ($duskAmbientKeys.Count -ne 20 -or $englishDuskAmbientKeys.Count -ne 20 -or
    (Compare-Object @($duskAmbientKeys.name | Sort-Object) `
        @($englishDuskAmbientKeys.name | Sort-Object)).Count -ne 0) {
    throw 'Dusknoir must have four ambient lines in each of five campaign phases.'
}
foreach ($entry in @($duskAmbientKeys + $englishDuskAmbientKeys)) {
    $value = [string]$entry.value
    $unsupported = @($value.ToCharArray() | Where-Object {
        [int]$_ -eq 45 -or [int]$_ -eq 8211 -or [int]$_ -eq 8212 -or
        [char]::IsSurrogate($_)
    })
    if ([string]::IsNullOrWhiteSpace($value) -or $unsupported.Count -gt 0) {
        throw "Dusknoir text contains an empty value, emoji, or unsupported dash in $($entry.name)."
    }
}
foreach ($key in $storyKeys) {
    $english = $englishStoryKeys | Where-Object name -ceq $key.name |
        Select-Object -First 1
    if ($null -eq $english -or [string]::IsNullOrWhiteSpace([string]$english.value)) {
        throw "English Story value is empty for $($key.name)."
    }
    $deParameters = @([regex]::Matches([string]$key.value, '\{[0-9]+(?::[^}]*)?\}') |
        ForEach-Object Value | Sort-Object -Unique)
    $enParameters = @([regex]::Matches([string]$english.value, '\{[0-9]+(?::[^}]*)?\}') |
        ForEach-Object Value | Sort-Object -Unique)
    if ((Compare-Object $deParameters $enParameters).Count -ne 0) {
        throw "Story format parameters differ for $($key.name)."
    }
}
$s1Keys = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_S1B_*' })
if ($s1Keys.Count -ne 5 -or
    @($storyKeys | Where-Object { [string]$_.value -eq '' }).Count -ne 0 -or
    @($storyKeys | Where-Object { $_.name -eq 'EOTA_STORY_WATCH_PROMPT' }).Count -ne 1) {
    throw 'German S1b Story resource must contain five non-empty boxes.'
}
$o2Keys = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O2_*' })
$s2Keys = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_S2_*' })
if ($o2Keys.Count -ne 0 -or $s2Keys.Count -ne 0) {
    throw 'Retired O2/S2 resources must not remain reachable.'
}
$s3Arena = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_S3_ARENA_*' })
$s3Fire = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_S3_FIRE_*' })
$o4 = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O4_*' })
$o5 = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O5_*' })
$o6 = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O6_*' })
$o8 = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O8_*' })
$o9 = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O9_*' })
$o10 = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O10_*' })
$o11Lines = @($storyKeys | Where-Object { $_.name -match '^EOTA_STORY_O11_[0-9]{3}$' })
$o11Replies = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O11_REPLY_*' })
$o11Answers = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O11_ANSWER_*' })
$o12 = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_O12_*' })
$s4 = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_S4_*' })
$s5Pre = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_S5_PRE_*' })
$s5Post = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_S5_POST_*' })
$s6 = @($storyKeys | Where-Object { $_.name -match '^EOTA_STORY_S6_[0-9]{3}$' })
$s6Duskull = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_S6_DUSKULL_*' })
if ($s3Arena.Count -ne 3 -or $s3Fire.Count -ne 8 -or
    $o4.Count -ne 10 -or $o5.Count -ne 10 -or $o6.Count -ne 10 -or
    $o8.Count -ne 10 -or $o9.Count -ne 11 -or $o10.Count -ne 10 -or
    $o11Lines.Count -ne 13 -or $o11Replies.Count -ne 3 -or
    $o11Answers.Count -ne 3 -or $o12.Count -ne 10 -or $s4.Count -ne 13 -or
    $s5Pre.Count -ne 3 -or $s5Post.Count -ne 9 -or $s6.Count -ne 11 -or
    $s6Duskull.Count -ne 2) {
    throw 'Implemented Story resources have an invalid chapter box count.'
}
$dusknoirActor = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_ACTOR_DUSKNOIR_*' })
$celebiActor = @($storyKeys | Where-Object { $_.name -like 'EOTA_STORY_ACTOR_CELEBI_*' })
if ($storyKeys.Count -ne 173 -or $dusknoirActor.Count -ne 5 -or
    $celebiActor.Count -ne 3 -or
    $story -notmatch "function Story\.TalkActor" -or
    $story -notmatch 'Campaign\.DeepestUnlockedIncomplete\(\)' -or
    $story -notmatch "EOTA_CELEBI_GUIDE_%02d" -or
    $story -notmatch 'EOTA_DUSKNOIR_AMBIENT_' -or
    $scenes -notmatch 'IntroState\.MarkS1b\(\)' -or
    $hubInit -notmatch 'IntroState\.Get\(\)\.intro_seen' -or
    [regex]::Matches($hubInit, "Story\.TalkActor\('(Dusknoir|Celebi)'\s*,\s*activator\)").Count -ne 2) {
    throw 'Celebi/Dusknoir lost their own derived actor-dialogue contract.'
}
if ([regex]::Matches($scenes, 'Registry\.Register\(\{').Count -ne 13) {
    throw 'The active registry must contain exactly thirteen Story chapters.'
}
if ($scenes -notmatch "Kinds = \{ boss_victory = true \}" -or
    $scenes -notmatch "context\.Entry\.Id == 'eota_snowbound_path'" -or
    $scenes -notmatch "show_cast\('EOTA_STORY_S3_ARENA'" -or
    $scenes -notmatch "\{ 'celebi', 'celebi', 'celebi' \}" -or
    $scenes -notmatch "context\.Runtime\.S3Part1Pending = true") {
    throw 'S3 must retain its three box boss arena half and durable hub handoff.'
}
[xml]$hubDe = Get-Content -Raw -LiteralPath $hubDePath
[xml]$hubEn = Get-Content -Raw -LiteralPath $hubEnPath
$hubDePhase = @($hubDe.root.data | Where-Object { $_.name -like 'CampaignPhase_*' })
$hubEnPhase = @($hubEn.root.data | Where-Object { $_.name -like 'CampaignPhase_*' })
$hubDeNames = @($hubDePhase.name | Sort-Object)
$hubEnNames = @($hubEnPhase.name | Sort-Object)
if ($hubDePhase.Count -ne 68 -or $hubEnPhase.Count -ne 68 -or
    (Compare-Object $hubDeNames $hubEnNames).Count -ne 0 -or
    [regex]::Matches($hubInit, "ShowServicePhase\('[A-Za-z0-9]+'\s*,\s*activator\)").Count -ne 17 -or
    $populationDialogue -match "SERVICE_SPEAKERS[\s\S]*'(Celebi|Dusknoir)'" -or
    $populationDialogue -notmatch 'StoryState\.CampaignPhase\(\)') {
    throw 'The seventeen service speakers lost their derived phase-line contract.'
}
[xml]$postDe = Get-Content -Raw -LiteralPath $postDePath
[xml]$postEn = Get-Content -Raw -LiteralPath $postEnPath
$postDePhase = @($postDe.root.data | Where-Object { $_.name -like 'CampaignPhase_Pelipper_*' })
$postEnPhase = @($postEn.root.data | Where-Object { $_.name -like 'CampaignPhase_Pelipper_*' })
if ($postDePhase.Count -ne 8 -or $postEnPhase.Count -ne 8 -or
    (Compare-Object @($postDePhase.name | Sort-Object) @($postEnPhase.name | Sort-Object)).Count -ne 0 -or
    [regex]::Matches($postInit, "say_phase\('Pelipper_(?:Clerk|Courier)'\)").Count -ne 2) {
    throw 'Pelipper phase dialogue is not separately localized and wired.'
}
if ($townHub -notmatch 'UI:BeginChoiceMenu\(text\(''Xatu_Menu_Title''\),\s*choices,\s*1,\s*7\)' -or
    [regex]::Matches($townHub, "Id = 'scene_s[1-6]'").Count -ne 5 -or
    [regex]::Matches($townHub, "Id = 'outline_o(?:4|5|6|8|9|10|11|12)'").Count -ne 8 -or
    $townHub -notmatch 'function TownHub\.ShowStoryReview\(\)' -or
    $townHub -notmatch "EOTA_STORY_REVIEW_TITLE") {
    throw 'Xatu and the review tool must expose all thirteen replayable Story chapters.'
}
if ($hubInit -notmatch "EOTA_STORY_REVIEW" -or
    $hubInit -notmatch 'TownHub\.ShowStoryReview\(\)' -or
    $hubInit -notmatch 'local function queue_story_review\(\)' -or
    [regex]::Matches($hubInit, 'if queue_story_review\(\) then return end').Count -ne 2 -or
    $hubInit -notmatch 'EOTA\.StoryReviewPending == true' -or
    $hubInit -notmatch 'story_review_started chapters=13' -or
    $intro -notmatch "'EOTA_STORY_REVIEW'" -or
    $storyReviewLauncher -notmatch "EnvironmentVariables\['EOTA_STORY_REVIEW'\] = '1'" -or
    $storyReviewLauncher -notmatch 'SceneCount = 13' -or
    $storyReviewLauncher -notmatch 'creates a disposable development quest save') {
    throw 'The direct non-persistent Story review launcher is incomplete.'
}
if ($storyDispatchHarness -notmatch 'for completed = 0, 13 do' -or
    $storyDispatchHarness -notmatch "EOTA_CELEBI_CLEAR_%02d" -or
    $storyDispatchHarness -notmatch 'celebi_posts\[\(completed % #celebi_posts\) \+ 1\]') {
    throw 'Celebi dialogue and post rotation are not tested for every completion count.'
}
[xml]$manifest = Get-Content -LiteralPath `
    (Join-Path $root 'quest\Echoes_of_the_Abyss\Mod.xml') -Raw
if ($manifest.Header.Namespace -cne 'echoes_of_the_abyss' -or
    $manifest.Header.Version -cne '0.8.1' -or
    $manifest.Header.GameVersion -cne '0.8.12.0' -or
    $manifest.Header.ModType -cne 'Quest') {
    throw 'The canonical Quest manifest contract changed during Story work.'
}
if ($storyRuntimeProbe -notmatch 'quest_count == 213' -or
    $storyRuntimeProbe -notmatch 'StoryProbeRenderedCount == 289' -or
    $storyDialogue -notmatch 'EOTA_STORY_BOSS_ENGINE_PROBE') {
    throw 'The real-engine DE/EN Story render probe is not wired to all resources.'
}
[pscustomobject]@{ Schema=1; Interfaces=7; RegistryEntries=13; GermanBoxes=139; Passed=$true }
