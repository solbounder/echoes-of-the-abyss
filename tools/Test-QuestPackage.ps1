[CmdletBinding()]
param(
    [string]$QuestRoot
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($QuestRoot)) {
    $QuestRoot = Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss'
}
$quest = [IO.Path]::GetFullPath($QuestRoot)
if (-not (Test-Path -LiteralPath $quest)) {
    throw "Quest root does not exist: $quest"
}

$manifestPath = Join-Path $quest 'Mod.xml'
$startParamsPath = Join-Path $quest 'Data\StartParams.xml'
foreach ($path in @($manifestPath, $startParamsPath)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Required quest package file is missing: $path"
    }
    try { [xml](Get-Content -LiteralPath $path -Raw) | Out-Null } catch {
        throw "Quest package XML is invalid: $path`n$($_.Exception.Message)"
    }
}

[xml]$manifest = Get-Content -LiteralPath $manifestPath -Raw
if ($manifest.Header.Namespace -cne 'echoes_of_the_abyss' -or
    $manifest.Header.ModType -cne 'Quest' -or
    $manifest.Header.Version -cne '0.8.6' -or
    $manifest.Header.GameVersion -cne '0.8.12.0') {
    throw 'Quest package manifest is outside the pinned Quest contract.'
}

$forbiddenDirectories = @(
    'SAVE', 'REPLAY', 'RESCUE', 'LOG', 'Screenshots', 'SCREENSHOT',
    'artifacts', 'bin', 'obj', '.git', '.vs')
$forbiddenExtensions = @('.dll', '.exe', '.pdb', '.rssv', '.rsqs', '.rgrs', '.dmp')
$files = @(Get-ChildItem -LiteralPath $quest -Recurse -File)
foreach ($file in $files) {
    $relative = $file.FullName.Substring($quest.Length).TrimStart([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
    $parts = $relative -split '[\\/]'
    if (@($parts | Where-Object { $forbiddenDirectories -contains $_ }).Count -gt 0) {
        throw "Quest package contains a forbidden runtime/build directory: $relative"
    }
    if ($forbiddenExtensions -contains $file.Extension.ToLowerInvariant()) {
        throw "Quest package contains a forbidden runtime/binary file: $relative"
    }
    if ($file.Length -gt 25MB) {
        throw "Quest package file exceeds the 25 MiB textual-content review boundary: $relative"
    }
}

foreach ($jsonFile in @($files | Where-Object {
        $_.Extension -ieq '.json' -or
        ($_.Extension -ieq '.idx' -and
            $_.FullName.StartsWith((Join-Path $quest 'Data'),
                [StringComparison]::OrdinalIgnoreCase)) })) {
    try { Get-Content -LiteralPath $jsonFile.FullName -Raw | ConvertFrom-Json | Out-Null } catch {
        throw "Quest package JSON is invalid: $($jsonFile.FullName)`n$($_.Exception.Message)"
    }
}

function Assert-IndexedFiles([string]$DataKind) {
    $dataRoot = Join-Path $quest "Data\\$DataKind"
    $indexPath = Join-Path $dataRoot 'index.idx'
    if (-not (Test-Path -LiteralPath $indexPath)) {
        throw "Quest package is missing its $DataKind index."
    }
    $index = (Get-Content -LiteralPath $indexPath -Raw | ConvertFrom-Json).Object
    $entries = @($index.PSObject.Properties | Where-Object { -not $_.Name.StartsWith('$') })
    foreach ($property in $entries) {
        $dataFile = Join-Path $dataRoot ($property.Name + '.json')
        if (-not (Test-Path -LiteralPath $dataFile)) {
            throw "Quest package $DataKind index references a missing file: $($property.Name).json"
        }
    }
    return $entries.Count
}

$itemCount = Assert-IndexedFiles 'Item'
$skillCount = Assert-IndexedFiles 'Skill'
$statusCount = Assert-IndexedFiles 'Status'
$zoneCount = Assert-IndexedFiles 'Zone'
$scriptRoot = Join-Path $quest 'Data\Script\echoes_of_the_abyss'
foreach ($module in @(
        'main.lua', 'state.lua', 'attempt.lua', 'campaign.lua', 'hub.lua', 'run.lua',
        'abyss_map.lua', 'secret_routes.lua', 'generated\abyss_catalog.lua',
        'boss.lua', 'level_cap.lua', 'missions.lua', 'mission_events.lua',
        'awakening.lua', 'event_battle.lua', 'event_misc.lua', 'event_mapgen.lua',
        'construction.lua', 'defeats.lua', 'dialogue.lua', 'event.lua',
        'event_single.lua', 'export.lua', 'recovery.lua',
        'team.lua', 'team_house.lua', 'town_hub.lua',
        'recruitment.lua', 'recruitment_catalog.lua', 'recruitment_menu.lua',
        'shop.lua', 'town.lua', 'facilities.lua', 'intro.lua',
        'settlement.lua', 'settlement_journal.lua')) {
    if (-not (Test-Path -LiteralPath (Join-Path $scriptRoot $module))) {
        throw "Quest package is missing required production module: $module"
    }
}

$retiredModules = @(
    'catalogs.lua', 'decisions.lua', 'decision_probe.lua', 'hook_probe.lua',
    'passives.lua', 'placeholder.lua', 'provisions.lua', 'provision_menu.lua',
    'rebalance.lua', 'rewards.lua', 'rng.lua', 'trace.lua',
    'economy_probe.lua', 'recovery_probe.lua', 'schema_fixture_probe.lua',
    'settlement_guard_probe.lua', 'settlement_probe.lua', 'state_probe.lua')
foreach ($module in $retiredModules) {
    if (Test-Path -LiteralPath (Join-Path $scriptRoot $module)) {
        throw "Quest package still contains retired v2 module: $module"
    }
}

$retiredService = Join-Path $scriptRoot 'services\spike_service'
$retiredServiceFiles = if (Test-Path -LiteralPath $retiredService -PathType Container) {
    @(Get-ChildItem -LiteralPath $retiredService -Recurse -File)
} else { @() }
if ($retiredServiceFiles.Count -gt 0) {
    throw 'Quest package still contains the retired seeded-run spike service.'
}

$itemIndex = (Get-Content -LiteralPath (Join-Path $quest 'Data\Item\index.idx') -Raw |
    ConvertFrom-Json).Object
$itemEntries = @($itemIndex.PSObject.Properties | Where-Object {
    -not $_.Name.StartsWith('$')
})
$expectedItems = @(
    'seed_empowerment',
    'gummi_rainbow',
    'gummi_dx',
    'food_tiny_apple'
)
$actualItems = @($itemEntries | ForEach-Object { $_.Name })
if ((($actualItems | Sort-Object) -join "`n") -cne
    (($expectedItems | Sort-Object) -join "`n")) {
    throw 'The Quest item index does not contain the exact EOTA item set.'
}

$zoneIndex = (Get-Content -LiteralPath (Join-Path $quest 'Data\Zone\index.idx') -Raw |
    ConvertFrom-Json).Object
foreach ($zoneProperty in @($zoneIndex.PSObject.Properties | Where-Object {
        -not $_.Name.StartsWith('$')
    })) {
    foreach ($mapSet in @($zoneProperty.Value.Maps)) {
        if ($null -ne $mapSet -and $mapSet -isnot [System.Array]) {
            throw "Zone index '$($zoneProperty.Name)' contains a scalar map set that the engine cannot deserialize."
        }
    }
}
foreach ($retiredZone in @('eota_abyss_early', 'eota_boss_spike', 'eota_placeholder')) {
    if ($null -ne $zoneIndex.$retiredZone) {
        throw "Quest package still indexes retired run zone '$retiredZone'."
    }
}
$echohavenGrounds = @($zoneIndex.eota_echohaven.Grounds)
foreach ($requiredGroundId in @('eota_echohaven', 'eota_team_house', 'eota_post_office')) {
    if ($requiredGroundId -notin $echohavenGrounds) {
        throw "Echohaven zone index does not register ground map '$requiredGroundId'."
    }
}
$echohavenZone = (Get-Content -LiteralPath (Join-Path $quest 'Data\Zone\eota_echohaven.json') -Raw |
    ConvertFrom-Json).Object
$echohavenZoneGrounds = @($echohavenZone.GroundMaps)
foreach ($requiredGroundId in @('eota_echohaven', 'eota_team_house', 'eota_post_office')) {
    if ($requiredGroundId -notin $echohavenZoneGrounds) {
        throw "Echohaven zone data does not register ground map '$requiredGroundId'."
    }
}
$groundPath = Join-Path $quest 'Data\Ground\eota_echohaven.rsground'
foreach ($requiredGround in @(
    $groundPath,
    (Join-Path $quest 'Data\Ground\eota_team_house.rsground'),
    (Join-Path $quest 'Data\Ground\eota_post_office.rsground'))) {
    if (-not (Test-Path -LiteralPath $requiredGround)) {
        throw "Quest package is missing owned ground map '$requiredGround'."
    }
}
$attributionPath = Join-Path $quest 'ATTRIBUTION.md'
$originsLicensePath = Join-Path $quest 'Licenses\PMDO-Origins-LICENSE.txt'
$originsReadmePath = Join-Path $quest 'Licenses\PMDO-Origins-README.txt'
foreach ($path in @($attributionPath, $originsLicensePath, $originsReadmePath)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Quest package is missing required Origins attribution: $path"
    }
}

$titlePath = Join-Path $quest 'Content\UI\Title.png'
$titleHash = '7CA78E156CCD7C7E289A33428CE4A1EF31899BA2FA614DA09308F4A87C569EEE'
if (-not (Test-Path -LiteralPath $titlePath)) {
    throw 'Quest package is missing its custom episode title logo.'
}
if ((Get-FileHash -Algorithm SHA256 -LiteralPath $titlePath).Hash -cne $titleHash) {
    throw 'Quest title logo differs from the reviewed custom asset.'
}
Add-Type -AssemblyName System.Drawing
$titleImage = [Drawing.Bitmap]::FromFile($titlePath)
try {
    if ($titleImage.Width -ne 245 -or $titleImage.Height -ne 160) {
        throw 'Quest title logo must be exactly 245x160 pixels for PMDO UI.'
    }
    $cornerAlpha = @(
        $titleImage.GetPixel(0, 0).A,
        $titleImage.GetPixel(244, 0).A,
        $titleImage.GetPixel(0, 159).A,
        $titleImage.GetPixel(244, 159).A)
    if (@($cornerAlpha | Where-Object { $_ -ne 0 }).Count -ne 0) {
        throw 'Quest title logo must retain transparent corners.'
    }
} finally {
    $titleImage.Dispose()
}
$attribution = [IO.File]::ReadAllText($attributionPath, [Text.Encoding]::UTF8)
foreach ($token in @(
    'base_camp_2.rsground', '9d864d1425f002b051e7a54fffc639988d8ef9c9',
    '100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140',
    'guild_hut.rsground',
    'F846EBC9F06CCA2120ECF1E84C4F6EB42A39DD0FE3CB00FBCC38954F1BF26954',
    'post_office.rsground',
    '442A490FCFD7EAA604A23BD14EDBDC63D9C2DC89EEC32CF58657590E289689C3')) {
    if ($attribution.IndexOf($token, [StringComparison]::Ordinal) -lt 0) {
        throw "Quest Origins attribution is missing '$token'."
    }
}
[xml]$startParams = Get-Content -LiteralPath $startParamsPath -Raw
if ($startParams.root.StartMap.Zone -cne 'eota_echohaven' -or
    [int]$startParams.root.StartMap.Segment -ne -1 -or
    [int]$startParams.root.StartMap.ID -ne 0) {
    throw 'Quest start parameters do not enter the owned Echohaven ground zone.'
}

[pscustomobject]@{
    Quest = $manifest.Header.Name
    Namespace = $manifest.Header.Namespace
    Files = $files.Count
    IndexedItems = $itemCount
    IndexedSkills = $skillCount
    IndexedZones = $zoneCount
    EchohavenGroundBytes = (Get-Item -LiteralPath $groundPath).Length
    Distribution = 'quest delta only; no runtime, saves, executables, or oversized files'
}
