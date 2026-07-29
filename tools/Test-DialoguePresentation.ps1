[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot `
    'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$dialoguePath = Join-Path $scriptRoot 'dialogue.lua'
$groundRoot = Join-Path $scriptRoot 'ground\eota_echohaven'
$biblePath = Join-Path $repoRoot 'docs\character-bible.md'

$dialogue = [IO.File]::ReadAllText($dialoguePath, [Text.Encoding]::UTF8)
$bible = [IO.File]::ReadAllText($biblePath, [Text.Encoding]::UTF8)

$speakers = [ordered]@{
    xatu = 'Speaker_Xatu'
    kecleon = 'Speaker_Kecleon'
    timburr = 'Speaker_Timburr'
    dusknoir = 'Speaker_Dusknoir'
    duskull = 'Speaker_Duskull'
    kangaskhan = 'Speaker_Kangaskhan'
    electivire = 'Speaker_Electivire'
    chatot = 'Speaker_Chatot'
    audino = 'Speaker_Audino'
    spinda = 'Speaker_Spinda'
    bidoof = 'Speaker_Bidoof'
    noctowl = 'Speaker_Noctowl'
    klefki = 'Speaker_Klefki'
    kirlia = 'Speaker_Kirlia'
    croagunk = 'Speaker_Croagunk'
    combee = 'Speaker_Combee'
    porygon2 = 'Speaker_Porygon2'
    makuhita = 'Speaker_Makuhita'
}

foreach ($entry in $speakers.GetEnumerator()) {
    foreach ($needle in @(
        "$($entry.Key) = {",
        "NameKey = '$($entry.Value)'",
        "Species = '$($entry.Key)'"
    )) {
        if ($dialogue.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
            throw "Dialogue speaker '$($entry.Key)' is missing '$needle'."
        }
    }
    if ($bible.IndexOf("## $(([cultureinfo]::InvariantCulture.TextInfo).ToTitleCase($entry.Key))",
            [StringComparison]::OrdinalIgnoreCase) -lt 0) {
        throw "Character bible is missing '$($entry.Key)'."
    }
}

foreach ($needle in @(
    'UI:SetSpeaker(name, true, definition.Species, definition.Form,',
    'UI:SetSpeakerEmotion(emotion(definition, emotion_alias), reverse == true)',
    'Gender.Unknown', 'STRINGS.MapStrings[key]', 'STRINGS:Format(resource(key), ...)',
    "Normal = 'Normal'", "Happy = 'Happy'", "Determined = 'Determined'",
    "Joyous = 'Joyous'", "Inspired = 'Inspired'", "Worried = 'Worried'",
    "Surprised = 'Surprised'", "Sigh = 'Sigh'"
)) {
    if ($dialogue.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Dialogue presentation contract is missing '$needle'."
    }
}

$speakerKeys = @($speakers.Values)
$textKeys = @(
    'TownGuide_Menu_Title', 'TownGuide_Menu_Overview', 'TownGuide_Menu_Team',
    'TownGuide_Menu_Expeditions', 'TownGuide_Menu_Facilities',
    'TownGuide_Onboarding_Prompt',
    'TownGuide_Overview', 'TownGuide_Team', 'TownGuide_Expeditions',
    'TownGuide_Facilities', 'Xatu_Recruitment_Welcome',
    'Xatu_Recruitment_Explanation', 'Xatu_Recruitment_Affinity_Short',
    'Xatu_Recruitment_Guarantee', 'Xatu_Recruitment_Goodbye'
)
$newKeys = $speakerKeys + $textKeys
$documents = @{}
foreach ($resource in @('strings.resx', 'strings.de.resx')) {
    $path = Join-Path $groundRoot $resource
    [xml]$document = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    $documents[$resource] = $document
    foreach ($key in $newKeys) {
        $nodes = @($document.SelectNodes("/root/data[@name='$key']/value"))
        if ($nodes.Count -ne 1 -or [string]::IsNullOrWhiteSpace($nodes[0].InnerText)) {
            throw "Localized dialogue resource '$key' must occur once in '$resource'."
        }
        if ($textKeys -contains $key -and
            $nodes[0].InnerText -match '^\s*(?:Xatu|Kecleon|Timburr|Dusknoir|Duskull|Kangaskhan|Electivire|Praktibalk|Zwirrfinst|Zwirrlicht|Kangama|Elevoltek)\s*:') {
            throw "New resource '$key' in '$resource' contains a manual speaker prefix."
        }
    }
    foreach ($node in @($document.SelectNodes(
                "/root/data[starts-with(@name,'Mission_') or starts-with(@name,'Noctowl_Office_')]/value"))) {
        if ($node.InnerText.IndexOf([char]0x00C2) -ge 0 -or
            $node.InnerText.IndexOf([char]0x00C3) -ge 0) {
            throw "Noctowl mission text contains mojibake in '$resource'."
        }
    }
}

$localizedFiles = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot `
        'quest\Echoes_of_the_Abyss') -Recurse -File -Filter '*.resx')
foreach ($localizedFile in $localizedFiles) {
    [xml]$localizedDocument = [IO.File]::ReadAllText(
        $localizedFile.FullName, [Text.Encoding]::UTF8)
    foreach ($valueNode in @($localizedDocument.SelectNodes('/root/data/value'))) {
        $value = [string]$valueNode.InnerText
        $unsupported = @($value.ToCharArray() | Where-Object {
            [int]$_ -eq 45 -or [int]$_ -eq 8211 -or [int]$_ -eq 8212 -or
            [char]::IsSurrogate($_)
        })
        if ($unsupported.Count -gt 0) {
            throw "Localized game text contains an unsupported dash or emoji in '$($localizedFile.FullName)'."
        }
    }
}

$englishNames = @{}
$germanNames = @{}
foreach ($key in $speakerKeys) {
    $englishNames[$key] = $documents['strings.resx'].SelectSingleNode(
        "/root/data[@name='$key']/value").InnerText
    $germanNames[$key] = $documents['strings.de.resx'].SelectSingleNode(
        "/root/data[@name='$key']/value").InnerText
}
foreach ($pair in @(
    @('Speaker_Timburr', 'Timburr', 'Praktibalk'),
    @('Speaker_Dusknoir', 'Dusknoir', 'Zwirrfinst'),
    @('Speaker_Duskull', 'Duskull', 'Zwirrlicht'),
    @('Speaker_Kangaskhan', 'Kangaskhan', 'Kangama'),
    @('Speaker_Electivire', 'Electivire', 'Elevoltek'),
    @('Speaker_Chatot', 'Chatot', 'Plaudagei'),
    @('Speaker_Audino', 'Audino', 'Ohrdoch'),
    @('Speaker_Spinda', 'Spinda', 'Pandirl'),
    @('Speaker_Bidoof', 'Bidoof', 'Bidiza'),
    @('Speaker_Noctowl', 'Noctowl', 'Noctuh'),
    @('Speaker_Klefki', 'Klefki', 'Clavion'),
    @('Speaker_Kirlia', 'Kirlia', 'Kirlia'),
    @('Speaker_Croagunk', 'Croagunk', 'Glibunkel'),
    @('Speaker_Combee', 'Combee', 'Wadribie'),
    @('Speaker_Porygon2', 'Porygon2', 'Porygon2'),
    @('Speaker_Makuhita', 'Makuhita', 'Makuhita')
)) {
    if ($englishNames[$pair[0]] -cne $pair[1] -or
        $germanNames[$pair[0]] -cne $pair[2]) {
        throw "Speaker localization '$($pair[0])' does not match the locked names."
    }
}

foreach ($rule in @(
    'Never write `Xatu:`',
    'Mechanical explanations are voluntary menu choices',
    'Emotion aliases are character-specific'
)) {
    if ($bible.IndexOf($rule, [StringComparison]::OrdinalIgnoreCase) -lt 0) {
        throw "Character bible is missing presentation rule '$rule'."
    }
}

[pscustomobject]@{
    Speakers = $speakers.Count
    PortraitSpecies = $speakers.Count
    LocalizedNewKeys = $newKeys.Count
    Languages = 'en,de'
    ManualSpeakerPrefixes = 0
    UnsupportedGlyphs = 0
    CharacterBible = $true
    Passed = $true
}
