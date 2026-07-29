[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$questRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'
$zoneDirectory = Join-Path $questRoot 'Data\Zone'
$scriptDirectory = Join-Path $questRoot 'Data\Script\echoes_of_the_abyss\zone'
$indexPath = Join-Path $zoneDirectory 'index.idx'
$importer = Join-Path $PSScriptRoot 'New-CampaignZones.ps1'
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)

$expectedProductCommit = 'f7f79d1b2ebaf13633a4387cdb8deba73353a533'
$expectedDumpAssetCommit = '9d864d1425f002b051e7a54fffc639988d8ef9c9'
$contracts = @(
    [pscustomobject]@{ Source='bramble_woods'; Target='eota_bramble_woods'; Boss='boss_beehive'; Floors=10; SourceHash='7D9ED771D2523D368FF4A2A859A6E06C1B9613EE82D345ACCDB6F4C6FFCE6B07'; Level=6; MobMin=4; MobMax=7; MobCount=17 },
    [pscustomobject]@{ Source='faultline_ridge'; Target='eota_faultline_ridge'; Boss='boss_lycanroc'; Floors=20; SourceHash='0A4CD92CB81CAB754DB99384A57ED0CB2DEE915FE88D1704E030AC1EF747E274' },
    [pscustomobject]@{ Source='flyaway_cliffs'; Target='eota_flyaway_cliffs'; Boss='boss_skarmbliss'; Floors=30; SourceHash='B42D5459D8AC09E92CCF1FEFD4944BA7A84C05D0CAAA7A6E69E3A88AAED7D472' },
    [pscustomobject]@{ Source='copper_quarry'; Target='eota_copper_quarry'; Boss='boss_fossil_sinnoh'; Floors=40; SourceHash='93A292580B25320AB6D9666CDFD3540958C1FF869794C7E6A61105F1184DC869' },
    [pscustomobject]@{ Source='thunderstruck_pass'; Target='eota_thunderstruck_pass'; Boss='boss_plus_minus_2'; Floors=50; SourceHash='33ABF277E69C371C3C6443AD45A6DA182083EBD38E8A9A201D24D9E9164D53B5' },
    [pscustomobject]@{ Source='veiled_ridge'; Target='eota_veiled_ridge'; Boss='boss_eclipse'; Floors=60; SourceHash='FF9D42B261AC9C6C3646825EBC99E687B8EF06F56D3E5F42EC7A599D28EC5249' },
    [pscustomobject]@{ Source='snowbound_path'; Target='eota_snowbound_path'; Boss='boss_eeveelution_2'; Floors=70; SourceHash='656A6C3775D50CC0DDA9D04D38E567AC4E6ADA6D33DD2438BE0215A583C23D02' },
    [pscustomobject]@{ Source='champions_road'; Target='eota_champions_road'; Boss='boss_dragon_2'; Floors=80; SourceHash='0DF6ACBAD352EDE9253C9EF857B9724CDF7EFB039B5D26E13D0E215CD4F555FA' },
    [pscustomobject]@{ Source='treacherous_mountain'; Target='eota_treacherous_mountain'; Boss='boss_trapper'; Floors=90; SourceHash='A3571D0CFD65FB87CD435E52D758B56E09F7F9B75FC4E4431A98B9AEB213C5CD'; Level=60; MobMin=50; MobMax=60; MobCount=21; SeedRate=1 },
    [pscustomobject]@{ Source='relic_tower'; Target='eota_relic_tower'; Boss='boss_celestial'; Floors=100; SourceHash='8A669A0F9D3F67A28FC2A2C6D19B4F202A6FEA522AFE8BB3069FF2020190DB31'; Level=70; MobMin=60; MobMax=70; MobCount=17; SeedRate=1 },
    [pscustomobject]@{ Source='moonlit_courtyard'; Target='eota_moonlit_courtyard'; Boss='boss_pink_wall'; Floors=110; SourceHash='71A5D8C4D715D9A9E3C6377CA1AA0E6B395BE46A94AF358FF08DDAE479515BC4'; Level=80; MobMin=70; MobMax=80; MobCount=25; SeedRate=1 },
    [pscustomobject]@{ Source='secret_garden'; Target='eota_secret_garden'; Boss='boss_cattle_pair'; Floors=120; SourceHash='241D2789F46BBD38B5EF4BBC10DDF95170AED83C3A2835DAC9A38F19E86BF858'; Level=90; MobMin=80; MobMax=90; MobCount=118; SeedRate=1 },
    [pscustomobject]@{ Source='guildmaster_trail'; Target='eota_guildmaster_trail'; Boss='boss_dragon_1'; Floors=130; SourceHash='029C2E554194A55B14EFBB6DB8A636E6FEC32D0CD1B43A6B40DC098C0C72E68C'; Level=100; MobMin=90; MobMax=100; MobCount=133; SeedRate=1 }
)

function Get-GitCommit([string]$Path) {
    $output = @(& git -C $Path rev-parse HEAD 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to read Git commit for '$Path': $($output -join [Environment]::NewLine)"
    }
    return $output[-1].ToString().Trim()
}

function Get-SegmentFloorCount([object]$Segment) {
    if ($Segment.'$type' -ceq 'RogueEssence.LevelGen.RangeDictSegment, RogueEssence') {
        return [int](($Segment.Floors.nodes | ForEach-Object { [int]$_.Range.Max } |
            Measure-Object -Maximum).Maximum)
    }
    return @($Segment.Floors).Count
}

function Get-SegmentFloor([object]$Segment, [int]$Index) {
    if ($Segment.'$type' -ceq 'RogueEssence.LevelGen.RangeDictSegment, RogueEssence') {
        return @($Segment.Floors.nodes | Where-Object {
            [int]$_.Range.Min -le $Index -and $Index -lt [int]$_.Range.Max
        } | Select-Object -First 1)[0].Item
    }
    return @($Segment.Floors)[$Index]
}

function Get-OutputHashes([string]$Root) {
    $rootZoneDirectory = Join-Path $Root 'Data\Zone'
    $rootScriptDirectory = Join-Path $Root 'Data\Script\echoes_of_the_abyss\zone'
    $paths = [ordered]@{
        'Data/Zone/index.idx' = (Join-Path $rootZoneDirectory 'index.idx')
    }
    foreach ($contract in $contracts) {
        $paths[('Data/Zone/' + $contract.Target + '.json')] =
            Join-Path $rootZoneDirectory ($contract.Target + '.json')
        $paths[('Data/Script/echoes_of_the_abyss/zone/' + $contract.Target + '/init.lua')] =
            Join-Path $rootScriptDirectory ($contract.Target + '\init.lua')
    }
    $hashes = [ordered]@{}
    foreach ($relativePath in $paths.Keys) {
        $path = $paths[$relativePath]
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Generated campaign output is missing: $path"
        }
        $hashes[$relativePath] = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    }
    return $hashes
}

function Assert-SameHashes([System.Collections.IDictionary]$Expected, [System.Collections.IDictionary]$Actual) {
    if ($Expected.Count -ne $Actual.Count) {
        throw 'The deterministic import changed its output file set.'
    }
    foreach ($path in $Expected.Keys) {
        if (-not $Actual.Contains($path) -or $Expected[$path] -cne $Actual[$path]) {
            throw "Campaign import is not byte-deterministic for '$path'."
        }
    }
}

function Invoke-IsolatedImporter([string]$TargetQuestRoot, [string]$Target) {
    # The five late-game JSON zones are large enough that invoking both imports
    # in one Windows PowerShell 5.1 process can exhaust its managed heap before
    # the validation pass. A child process gives each deterministic import a
    # clean heap and an observable exit code.
    $powershell = (Get-Process -Id $PID).Path
    $output = @(& $powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass `
        -File $importer -UpstreamRoot $upstream -QuestRoot $TargetQuestRoot `
        -Target $Target 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "Isolated campaign import failed for '$TargetQuestRoot':`n$($output -join [Environment]::NewLine)"
    }
}

function Remove-VerifiedTestRoot([string]$Path) {
    $fullPath = [IO.Path]::GetFullPath($Path).TrimEnd(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar)
    $tempPrefix = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $leaf = Split-Path -Leaf $fullPath
    if (-not $fullPath.StartsWith($tempPrefix, [StringComparison]::OrdinalIgnoreCase) -or
        -not $leaf.StartsWith('eota-campaign-zone-import-', [StringComparison]::Ordinal)) {
        throw "Refusing to recursively remove unverified campaign-import test root '$fullPath'."
    }
    if (Test-Path -LiteralPath $fullPath) {
        Remove-Item -LiteralPath $fullPath -Recurse -Force
    }
}

function Get-RegularMobSpawns([object]$Zone) {
    $mobs = @()
    foreach ($segment in @($Zone.Segments)) {
        foreach ($step in @($segment.ZoneSteps)) {
            if ($step.'$type' -notlike '*TeamSpawnZoneStep*') {
                continue
            }
            foreach ($spawnEntry in @($step.Spawns)) {
                $mob = $spawnEntry.Spawn.Spawn
                if ($null -ne $mob -and $null -ne $mob.BaseForm.Species -and
                    $null -ne $mob.Level.Min -and $null -ne $mob.Level.Max) {
                    $mobs += $mob
                }
            }
        }
    }
    return @($mobs)
}

$dumpAsset = Join-Path $upstream 'DumpAsset'
if ((Get-GitCommit $upstream) -cne $expectedProductCommit) {
    throw "Unexpected PMDODump commit; expected $expectedProductCommit."
}
if ((Get-GitCommit $dumpAsset) -cne $expectedDumpAssetCommit) {
    throw "Unexpected DumpAsset commit; expected $expectedDumpAssetCommit."
}
foreach ($contract in $contracts) {
    $sourcePath = Join-Path $dumpAsset ('Data\Zone\' + $contract.Source + '.json')
    $sourceHash = (Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash
    if ($sourceHash -cne $contract.SourceHash) {
        throw "Pinned source hash mismatch for '$($contract.Source)'."
    }
}
Write-Verbose 'Pinned campaign source hashes verified.'

$canonicalBefore = Get-OutputHashes $questRoot
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('eota-campaign-zone-import-' + [Guid]::NewGuid().ToString('N'))
$firstQuestRoot = Join-Path $tempRoot 'first'
$secondQuestRoot = Join-Path $tempRoot 'second'
try {
    foreach ($root in @($firstQuestRoot, $secondQuestRoot)) {
        $tempZoneDirectory = Join-Path $root 'Data\Zone'
        New-Item -ItemType Directory -Force -Path $tempZoneDirectory | Out-Null
        Copy-Item -LiteralPath $indexPath -Destination (Join-Path $tempZoneDirectory 'index.idx')
    }

    foreach ($contract in $contracts) {
        Write-Verbose "Importing '$($contract.Target)' in two isolated processes."
        Invoke-IsolatedImporter $firstQuestRoot $contract.Target
        Invoke-IsolatedImporter $secondQuestRoot $contract.Target
    }
    Write-Verbose 'All isolated campaign imports completed.'
    $firstHashes = Get-OutputHashes $firstQuestRoot
    $secondHashes = Get-OutputHashes $secondQuestRoot
    Assert-SameHashes $firstHashes $secondHashes
    Assert-SameHashes $canonicalBefore $firstHashes
}
finally {
    Remove-VerifiedTestRoot $tempRoot
}
Write-Verbose 'Temporary campaign imports removed.'
$canonicalAfter = Get-OutputHashes $questRoot
Assert-SameHashes $canonicalBefore $canonicalAfter

$index = ([IO.File]::ReadAllText($indexPath, [Text.Encoding]::UTF8) | ConvertFrom-Json).Object
foreach ($contract in $contracts) {
    Write-Verbose "Validating generated campaign zone '$($contract.Target)'."
    $zonePath = Join-Path $zoneDirectory ($contract.Target + '.json')
    $scriptPath = Join-Path $scriptDirectory ($contract.Target + '\init.lua')
    $rawZone = [IO.File]::ReadAllText($zonePath, [Text.Encoding]::UTF8)
    $zone = ($rawZone | ConvertFrom-Json).Object
    $entry = $index.PSObject.Properties[$contract.Target].Value

    if ($null -eq $entry -or $entry.CountedFloors -ne $contract.Floors -or
        @($entry.Maps[0]).Count -ne $contract.Floors) {
        throw "Zone index contract is invalid for '$($contract.Target)'."
    }
    if ((Get-SegmentFloorCount $zone.Segments[0]) -ne $contract.Floors -or
        $zone.Released -ne $true) {
        throw "Main-floor contract is invalid for '$($contract.Target)'."
    }
    if ($zone.Segments[0].'$type' -cne 'RogueEssence.LevelGen.RangeDictSegment, RogueEssence' -or
        @($zone.Segments[0].Floors.nodes).Count -ge $contract.Floors) {
        throw "Compact reusable-floor contract is invalid for '$($contract.Target)'."
    }
    if ($zone.NoEXP -ne $false -or [int]$zone.ExpPercent -le 0) {
        throw "Campaign zone '$($contract.Target)' does not award experience."
    }
    $missionSteps = @($zone.Segments[0].ZoneSteps | Where-Object {
        $_.'$type' -ceq 'RogueEssence.LevelGen.ScriptZoneStep, RogueEssence' -and
        $_.Script -ceq 'EotaSpawnMissions' -and $_.ArgTable -ceq '{}'
    })
    $seedSteps = @($zone.Segments[0].ZoneSteps | Where-Object {
        $_.'$type' -ceq 'RogueEssence.LevelGen.ScriptZoneStep, RogueEssence' -and
        $_.Script -ceq 'EotaSpawnEmpowermentSeed'
    })
    $foodSteps = @($zone.Segments[0].ZoneSteps | Where-Object {
        $_.'$type' -ceq 'RogueEssence.LevelGen.ScriptZoneStep, RogueEssence' -and
        $_.Script -ceq 'EotaSpawnFoodFinderApple'
    })
    $roomSteps = @($zone.Segments[0].ZoneSteps | Where-Object {
        $_.'$type' -ceq 'RogueEssence.LevelGen.ScriptZoneStep, RogueEssence' -and
        $_.Script -ceq 'EotaTagSpecialSkillRooms' -and $_.ArgTable -ceq '{}'
    })
    $expectedSeedSteps = if ([int]$contract.SeedRate -gt 0) { 1 } else { 0 }
    if ($missionSteps.Count -ne 1 -or $foodSteps.Count -ne 1 -or
        $roomSteps.Count -ne 1 -or
        $seedSteps.Count -ne $expectedSeedSteps -or
        ($expectedSeedSteps -eq 1 -and (
            $seedSteps[0].ArgTable -notmatch 'RatePerThousand = 1' -or
            $seedSteps[0].ArgTable -notmatch ('RegularFloors = ' + ($contract.Floors - 1)))) -or
        $rawZone -match '(?i)"ActionScript"\s*:' -or
        $rawZone -match '(?i)"Script"\s*:\s*"(?!EotaSpawnMissions"|EotaSpawnEmpowermentSeed"|EotaSpawnFoodFinderApple"|EotaTagSpecialSkillRooms")' -or
        $rawZone -match '(?i)(?:ScriptGenStep|BattleScriptEvent)' -or
        $rawZone -match '"MapID"\s*:\s*"end_') {
        throw "Mission hook or sanitized story contract failed in '$($contract.Target)'."
    }

    if ($null -ne $contract.Level) {
        $mobs = @(Get-RegularMobSpawns $zone)
        $levels = @()
        foreach ($mob in $mobs) {
            $levels += [int]$mob.Level.Min
            $levels += [int]$mob.Level.Max
        }
        $actualMin = ($levels | Measure-Object -Minimum).Minimum
        $actualMax = ($levels | Measure-Object -Maximum).Maximum
        if ($zone.Level -ne $contract.Level -or $mobs.Count -ne $contract.MobCount -or
            $actualMin -ne $contract.MobMin -or $actualMax -ne $contract.MobMax) {
            throw "Scaled regular encounter contract is invalid for '$($contract.Target)'."
        }
        if ($zone.NoEXP -ne $false -or $zone.ExpPercent -ne 100 -or
            $zone.LevelCap -ne $false -or $zone.TeamSize -ne -1 -or
            $zone.MoneyRestrict -ne $false -or $zone.BagRestrict -ne -1 -or
            $zone.KeepTreasure -ne $false -or $zone.Rogue -ne 1) {
            throw "Persistent-party entry contract is invalid for '$($contract.Target)'."
        }
    }

    $lastFloor = Get-SegmentFloor $zone.Segments[0] ($contract.Floors - 1)
    $mapIds = @($lastFloor.GenSteps.Value | Where-Object { $null -ne $_.MapID } | ForEach-Object { $_.MapID })
    if ($lastFloor.'$type' -cne 'RogueEssence.LevelGen.LoadGen, RogueEssence' -or
        $mapIds.Count -ne 1 -or $mapIds[0] -cne $contract.Boss) {
        throw "Boss terminus is invalid for '$($contract.Target)'."
    }

    $script = [IO.File]::ReadAllText($scriptPath, [Text.Encoding]::UTF8)
    if ($script -notmatch [regex]::Escape("local ZONE_ID = '$($contract.Target)'") -or
        $script -notmatch [regex]::Escape("local BOSS_MAP = '$($contract.Boss)'") -or
        $script -match 'require\s+[''"]origin' -or $script -match '\bCOMMON\b' -or
        $script -match '\bSV\.') {
        throw "Generic zone script contract is invalid for '$($contract.Target)'."
    }
    if ($script -notmatch 'EOTA\.Run\.EnterSegment\(' -or
        $script -notmatch 'EOTA\.Run\.ExitSegment\(' -or
        $script -match 'local CLEARED|EOTA\.Run\.FinishSegment') {
        throw "Zone '$($contract.Target)' does not delegate side-segment lifecycle."
    }

    Remove-Variable rawZone,zone,entry,lastFloor,mapIds,script -ErrorAction SilentlyContinue
    [GC]::Collect()
    [GC]::WaitForPendingFinalizers()
}

[pscustomobject]@{
    ProductCommit = $expectedProductCommit
    DumpAssetCommit = $expectedDumpAssetCommit
    ImportedZones = $contracts.Count
    TotalMainFloors = ($contracts | Measure-Object -Property Floors -Sum).Sum
    DeterministicFiles = $canonicalAfter.Count
    Passed = $true
}
