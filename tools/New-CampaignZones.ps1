[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$QuestRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss'),
    [string]$Target
)

$ErrorActionPreference = 'Stop'

$expectedProductCommit = 'f7f79d1b2ebaf13633a4387cdb8deba73353a533'
$expectedDumpAssetCommit = '9d864d1425f002b051e7a54fffc639988d8ef9c9'
$retiredZoneIds = @('eota_abyss_early', 'eota_boss_spike', 'eota_placeholder')
# Legacy declarations are retained below only as a readable audit of the
# original 13-route import.  The manifest override after the block is the
# canonical source used by generation.
$imports = @(
    [pscustomobject]@{
        Source = 'bramble_woods'; Target = 'eota_bramble_woods'; Boss = 'boss_beehive'
        SourceHash = '7D9ED771D2523D368FF4A2A859A6E06C1B9613EE82D345ACCDB6F4C6FFCE6B07'
        BossHash = 'D4D7203A66321D08FB8ABA64E7E8B3410AE71A1210E3504949FDC78D689716F0'
        TargetLevel = 6; MobLevelMin = 4; MobLevelMax = 7
        SourceMobLevelMin = 5; SourceMobLevelMax = 14; SourceMobCount = 17
    },
    [pscustomobject]@{
        Source = 'faultline_ridge'; Target = 'eota_faultline_ridge'; Boss = 'boss_lycanroc'
        SourceHash = '0A4CD92CB81CAB754DB99384A57ED0CB2DEE915FE88D1704E030AC1EF747E274'
        BossHash = 'F54098B0FAE7586B26F33B8EC7A0638BB6E9CC01710926888D9F1CB18B1E4D4E'
    },
    [pscustomobject]@{
        Source = 'flyaway_cliffs'; Target = 'eota_flyaway_cliffs'; Boss = 'boss_skarmbliss'
        SourceHash = 'B42D5459D8AC09E92CCF1FEFD4944BA7A84C05D0CAAA7A6E69E3A88AAED7D472'
        BossHash = 'C93DDB0C35962A7FDCA6E6E60E0F4403E60600C2A2A2C5871200A3EC1A4DA056'
    },
    [pscustomobject]@{
        Source = 'copper_quarry'; Target = 'eota_copper_quarry'; Boss = 'boss_fossil_sinnoh'
        SourceHash = '93A292580B25320AB6D9666CDFD3540958C1FF869794C7E6A61105F1184DC869'
        BossHash = '3945BF2215AD5431007C9A19AAEADBB16BFA65189CD122E87ED0CAE4C9408142'
    },
    [pscustomobject]@{
        Source = 'thunderstruck_pass'; Target = 'eota_thunderstruck_pass'; Boss = 'boss_plus_minus_2'
        SourceHash = '33ABF277E69C371C3C6443AD45A6DA182083EBD38E8A9A201D24D9E9164D53B5'
        BossHash = 'D5A271C1537C00A9A3CA1BE1EF2F3BDED9EEE577B4DC088FE21D6230C05D0E53'
    },
    [pscustomobject]@{
        Source = 'veiled_ridge'; Target = 'eota_veiled_ridge'; Boss = 'boss_eclipse'
        SourceHash = 'FF9D42B261AC9C6C3646825EBC99E687B8EF06F56D3E5F42EC7A599D28EC5249'
        BossHash = '2C6C75688E040F1F58329D3DF86519B772034A20BB6FF62C770A7E2B280F2FD9'
    },
    [pscustomobject]@{
        Source = 'snowbound_path'; Target = 'eota_snowbound_path'; Boss = 'boss_eeveelution_2'
        SourceHash = '656A6C3775D50CC0DDA9D04D38E567AC4E6ADA6D33DD2438BE0215A583C23D02'
        BossHash = '3599466E2B4553B7CA80B7E74AC115F4BBDEB3394172C4D7D47BC69CBCDECC72'
    },
    [pscustomobject]@{
        Source = 'champions_road'; Target = 'eota_champions_road'; Boss = 'boss_dragon_2'
        SourceHash = '0DF6ACBAD352EDE9253C9EF857B9724CDF7EFB039B5D26E13D0E215CD4F555FA'
        BossHash = '0BBC18130EFCAB3D07ABF519AD2704BD7242963963A5A3589E4B72FC1036BCA6'
    },
    [pscustomobject]@{
        Source = 'treacherous_mountain'; Target = 'eota_treacherous_mountain'; Boss = 'boss_trapper'
        SourceHash = 'A3571D0CFD65FB87CD435E52D758B56E09F7F9B75FC4E4431A98B9AEB213C5CD'
        BossHash = '849FFF49EC3695533190E7C36727E555BC8E4E0C3AC10B3EA2EF48B90B5F6312'
        TargetLevel = 60; MobLevelMin = 50; MobLevelMax = 60
        SourceMobLevelMin = 34; SourceMobLevelMax = 39; SourceMobCount = 21
    },
    [pscustomobject]@{
        Source = 'relic_tower'; Target = 'eota_relic_tower'; Boss = 'boss_celestial'
        SourceHash = '8A669A0F9D3F67A28FC2A2C6D19B4F202A6FEA522AFE8BB3069FF2020190DB31'
        BossHash = '41DEDDCE8AF519056AF88DB1163B5D54456DC2161F6A0F8DC9B004C8D57C154A'
        TargetLevel = 70; MobLevelMin = 60; MobLevelMax = 70
        SourceMobLevelMin = 32; SourceMobLevelMax = 42; SourceMobCount = 17
    },
    [pscustomobject]@{
        Source = 'moonlit_courtyard'; Target = 'eota_moonlit_courtyard'; Boss = 'boss_pink_wall'
        SourceHash = '71A5D8C4D715D9A9E3C6377CA1AA0E6B395BE46A94AF358FF08DDAE479515BC4'
        BossHash = '97F334D6778D156A8780B3D7F9315AAAC6C8F1940A3F917B3FC585B71872EB04'
        TargetLevel = 80; MobLevelMin = 70; MobLevelMax = 80
        SourceMobLevelMin = 19; SourceMobLevelMax = 26; SourceMobCount = 25
    },
    [pscustomobject]@{
        Source = 'secret_garden'; Target = 'eota_secret_garden'; Boss = 'boss_cattle_pair'
        SourceHash = '241D2789F46BBD38B5EF4BBC10DDF95170AED83C3A2835DAC9A38F19E86BF858'
        BossHash = '4667DFAFB573FD996BEFB85CEF354E419A56FBF340E2F2C49C359377BE15C1BA'
        TargetLevel = 90; MobLevelMin = 80; MobLevelMax = 90
        SourceMobLevelMin = 3; SourceMobLevelMax = 54; SourceMobCount = 118
    },
    [pscustomobject]@{
        Source = 'guildmaster_trail'; Target = 'eota_guildmaster_trail'; Boss = 'boss_dragon_1'
        SourceHash = '029C2E554194A55B14EFBB6DB8A636E6FEC32D0CD1B43A6B40DC098C0C72E68C'
        BossHash = 'A93BFD40D785F4BBE8D116C8A14E904A1C18E221CD3027592B25F336099EC4C5'
        TargetLevel = 100; MobLevelMin = 90; MobLevelMax = 100
        SourceMobLevelMin = 3; SourceMobLevelMax = 50; SourceMobCount = 133
    }
)

$manifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\source\abyss-map\route.json'
$manifest = [IO.File]::ReadAllText($manifestPath, [Text.Encoding]::UTF8) | ConvertFrom-Json
$imports = @($manifest.routes | ForEach-Object {
    $route = $_
    [pscustomobject]@{
        Source = [string]$route.source
        Target = [string]$route.id
        Boss = [string]$route.boss
        SourceHash = [string]$route.sourceHash
        BossHash = [string]$route.bossHash
        RouteKind = [string]$route.kind
        MoneyOrder = if ([string]$route.kind -ceq 'main') { [int]$route.order } else { [int]$route.afterOrder }
        EntryRules = [string]$route.entryRules
        Rules = $route.rules
        TargetLevel = if ($null -ne $route.targetLevel) { [int]$route.targetLevel } else { $null }
        MobLevelMin = if ($null -ne $route.mobLevelMin) { [int]$route.mobLevelMin } else { $null }
        MobLevelMax = if ($null -ne $route.mobLevelMax) { [int]$route.mobLevelMax } else { $null }
        SourceMobLevelMin = if ($null -ne $route.sourceMobLevelMin) { [int]$route.sourceMobLevelMin } else { $null }
        SourceMobLevelMax = if ($null -ne $route.sourceMobLevelMax) { [int]$route.sourceMobLevelMax } else { $null }
        SourceMobCount = if ($null -ne $route.sourceMobCount) { [int]$route.sourceMobCount } else { $null }
    }
})

for ($campaignIndex = 0; $campaignIndex -lt $imports.Count; $campaignIndex++) {
    $imports[$campaignIndex] | Add-Member -NotePropertyName CampaignOrder `
        -NotePropertyValue $campaignIndex
}
if (-not [string]::IsNullOrWhiteSpace($Target)) {
    $imports = @($imports | Where-Object { $_.Target -ceq $Target })
    if ($imports.Count -ne 1) {
        throw "Unknown campaign import target '$Target'."
    }
}

function Get-GitCommit([string]$Path) {
    $output = @(& git -C $Path rev-parse HEAD 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to read the Git commit for '$Path': $($output -join [Environment]::NewLine)"
    }
    return $output[-1].ToString().Trim()
}

function Assert-Hash([string]$Path, [string]$Expected, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "$Label is missing: $Path"
    }
    $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    if ($actual -cne $Expected) {
        throw "$Label SHA-256 mismatch. Expected $Expected but found $actual at '$Path'."
    }
}

function Write-Utf8NoBom([string]$Path, [string]$Text) {
    $directory = Split-Path -Parent $Path
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    $normalized = $Text.Replace("`r`n", "`n").TrimEnd() + "`n"
    $encoding = New-Object Text.UTF8Encoding($false)
    for ($attempt = 1; $attempt -le 10; $attempt++) {
        try {
            [IO.File]::WriteAllText($Path, $normalized, $encoding)
            return
        }
        catch [IO.IOException] {
            if ($attempt -eq 10) {
                throw "Unable to write deterministic campaign output '$Path' after $attempt attempts: $($_.Exception.Message)"
            }
            Start-Sleep -Milliseconds 200
        }
    }
}

function Write-Json([string]$Path, [object]$Value) {
    Write-Utf8NoBom $Path ($Value | ConvertTo-Json -Depth 100)
}

function Read-Json([string]$Path) {
    return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8) | ConvertFrom-Json
}

function Test-ContainsScriptDependency([object]$Value) {
    if ($null -eq $Value) {
        return $false
    }
    $json = $Value | ConvertTo-Json -Depth 100 -Compress
    return $json -match '(?i)"(?:Script|ActionScript)"\s*:' -or
        $json -match '(?i)(?:ScriptGenStep|ScriptZoneStep|BattleScriptEvent)'
}

function Remove-ScriptDependentSteps([object]$Zone) {
    $removed = 0
    foreach ($segment in @($Zone.Segments)) {
        $zoneSteps = @($segment.ZoneSteps)
        $safeZoneSteps = @($zoneSteps | Where-Object { -not (Test-ContainsScriptDependency $_) })
        $removed += $zoneSteps.Count - $safeZoneSteps.Count
        $segment.ZoneSteps = $safeZoneSteps

        $floors = if ($null -ne $segment.Floors) { @($segment.Floors) } else { @($segment.BaseFloor) }
        foreach ($floor in $floors) {
            if ($null -eq $floor -or $null -eq $floor.GenSteps) {
                continue
            }
            $genSteps = @($floor.GenSteps)
            $safeGenSteps = @($genSteps | Where-Object { -not (Test-ContainsScriptDependency $_) })
            $removed += $genSteps.Count - $safeGenSteps.Count
            $floor.GenSteps = $safeGenSteps
        }
    }
    return $removed
}

function Remove-UnreachableOriginsTerminalSegments([object]$Zone) {
    $segments = @($Zone.Segments)
    $keepCount = $segments.Count
    while ($keepCount -gt 1) {
        $json = $segments[$keepCount - 1] | ConvertTo-Json -Depth 100 -Compress
        if ($json -notmatch '"MapID":"end_[^"]+"') {
            break
        }
        $keepCount--
    }

    # Removing a segment from the middle would renumber optional destinations.
    # The pinned sources currently need only a trailing, script-routed Origins
    # story terminus removed; fail closed if that contract ever changes.
    for ($index = 1; $index -lt $keepCount; $index++) {
        $json = $segments[$index] | ConvertTo-Json -Depth 100 -Compress
        if ($json -match '"MapID":"end_[^"]+"') {
            throw 'An Origins terminal segment appeared before another optional segment.'
        }
    }

    $removed = $segments.Count - $keepCount
    if ($removed -gt 0) {
        $Zone.Segments = @($segments[0..($keepCount - 1)])
    }
    return $removed
}

function New-BossFloor([string]$MapId) {
    $effect = [ordered]@{}
    foreach ($name in @(
        'UniversalStates', 'BeforeTryActions', 'BeforeActions', 'OnActions',
        'BeforeExplosions', 'BeforeHits', 'OnHits', 'OnHitTiles', 'AfterActions',
        'ElementEffects', 'OnEquips', 'OnPickups', 'BeforeStatusAdds',
        'OnStatusAdds', 'OnStatusRemoves', 'OnMapStatusAdds',
        'OnMapStatusRemoves', 'OnMapStarts', 'OnTurnStarts', 'OnTurnEnds',
        'OnMapTurnEnds', 'OnWalks', 'OnDeaths', 'OnRefresh', 'OnMapRefresh',
        'ModifyHPs', 'RestoreHPs', 'InitActionData'
    )) {
        $effect[$name] = @()
    }
    $effect.OnMapRefresh = @(
        [pscustomobject][ordered]@{
            Key = [pscustomobject][ordered]@{ str = @(0) }
            Value = [pscustomobject][ordered]@{ '$type' = 'PMDC.Dungeon.MapNoRescueEvent, PMDC' }
        }
    )

    return [pscustomobject][ordered]@{
        '$type' = 'RogueEssence.LevelGen.LoadGen, RogueEssence'
        GenSteps = @(
            [pscustomobject][ordered]@{
                Key = [pscustomobject][ordered]@{ str = @(-7) }
                Value = [pscustomobject][ordered]@{
                    '$type' = 'RogueEssence.LevelGen.MappedRoomStep`1[[RogueEssence.LevelGen.MapLoadContext, RogueEssence]], RogueEssence'
                    MapID = $MapId
                }
            },
            [pscustomobject][ordered]@{
                Key = [pscustomobject][ordered]@{ str = @(-6) }
                Value = [pscustomobject][ordered]@{
                    '$type' = 'PMDC.LevelGen.MapTimeLimitStep`1[[RogueEssence.LevelGen.MapLoadContext, RogueEssence]], PMDC'
                    TimeLimit = 600
                }
            },
            [pscustomobject][ordered]@{
                Key = [pscustomobject][ordered]@{ str = @(-6) }
                Value = [pscustomobject][ordered]@{
                    '$type' = 'RogueEssence.LevelGen.MapEffectStep`1[[RogueEssence.LevelGen.MapLoadContext, RogueEssence]], RogueEssence'
                    Effect = [pscustomobject]$effect
                }
            }
        )
        Comment = 'EOTA campaign boss arena; Origins story exits intentionally omitted.'
    }
}

function Get-FloorMapIds([object]$Floor) {
    if ($null -eq $Floor -or $null -eq $Floor.GenSteps) {
        return @()
    }
    return @($Floor.GenSteps.Value | Where-Object { $null -ne $_.MapID } | ForEach-Object { $_.MapID })
}

function Set-CampaignBossFloor([object]$Zone, [string]$BossMap) {
    if (@($Zone.Segments).Count -eq 0 -or $null -eq $Zone.Segments[0].Floors) {
        throw 'The campaign source must have a layered main segment at index 0.'
    }
    $floors = @($Zone.Segments[0].Floors)
    if ($floors.Count -eq 0) {
        throw 'The campaign source main segment has no floors.'
    }

    $lastFloor = $floors[-1]
    $lastMapIds = @(Get-FloorMapIds $lastFloor)
    $replaceTerminal = $lastFloor.'$type' -ceq 'RogueEssence.LevelGen.LoadGen, RogueEssence' -and
        $lastMapIds.Count -eq 1 -and $lastMapIds[0] -clike 'end_*'
    if ($replaceTerminal) {
        $floors[-1] = New-BossFloor $BossMap
    }
    else {
        $floors += New-BossFloor $BossMap
    }
    $Zone.Segments[0].Floors = $floors
    return $replaceTerminal
}

function Get-RegularMobSpawns([object]$Zone) {
    $mobs = @()
    foreach ($segment in @($Zone.Segments)) {
        foreach ($step in @($segment.ZoneSteps)) {
            if ($step.'$type' -notlike '*TeamSpawnZoneStep*') {
                continue
            }
            foreach ($entry in @($step.Spawns)) {
                $mob = $entry.Spawn.Spawn
                if ($null -ne $mob -and $null -ne $mob.BaseForm.Species -and
                    $null -ne $mob.Level.Min -and $null -ne $mob.Level.Max) {
                    $mobs += $mob
                }
            }
        }
    }
    return @($mobs)
}

function Convert-MobLevel(
    [int]$Value,
    [int]$SourceMin,
    [int]$SourceMax,
    [int]$TargetMin,
    [int]$TargetMax
) {
    if ($SourceMax -le $SourceMin) {
        return $TargetMax
    }
    $ratio = ($Value - $SourceMin) / [double]($SourceMax - $SourceMin)
    $scaled = $TargetMin + ($ratio * ($TargetMax - $TargetMin))
    return [int][Math]::Round($scaled, [MidpointRounding]::AwayFromZero)
}

function Set-ScaledPersistentProgression([object]$Zone, [object]$Definition) {
    $mobs = @(Get-RegularMobSpawns $Zone)
    if ($mobs.Count -ne $Definition.SourceMobCount) {
        throw "Regular mob count mismatch for '$($Definition.Source)'. Expected $($Definition.SourceMobCount), found $($mobs.Count)."
    }

    $sourceLevels = @()
    foreach ($mob in $mobs) {
        $sourceLevels += [int]$mob.Level.Min
        $sourceLevels += [int]$mob.Level.Max
    }
    $actualMin = ($sourceLevels | Measure-Object -Minimum).Minimum
    $actualMax = ($sourceLevels | Measure-Object -Maximum).Maximum
    if ($actualMin -ne $Definition.SourceMobLevelMin -or
        $actualMax -ne $Definition.SourceMobLevelMax) {
        throw "Regular mob level range mismatch for '$($Definition.Source)'. Expected $($Definition.SourceMobLevelMin)-$($Definition.SourceMobLevelMax), found $actualMin-$actualMax."
    }

    foreach ($mob in $mobs) {
        $mob.Level.Min = Convert-MobLevel ([int]$mob.Level.Min) `
            $Definition.SourceMobLevelMin $Definition.SourceMobLevelMax `
            $Definition.MobLevelMin $Definition.MobLevelMax
        $mob.Level.Max = Convert-MobLevel ([int]$mob.Level.Max) `
            $Definition.SourceMobLevelMin $Definition.SourceMobLevelMax `
            $Definition.MobLevelMin $Definition.MobLevelMax
    }

    # The five high-level routes are adaptations of released Origins content,
    # not reset/challenge dungeons.  These flags align them with the Quest's
    # classic persistent-party contract while leaving their content pools and
    # generators intact.
    $Zone.Level = $Definition.TargetLevel
    $Zone.NoEXP = $false
    $Zone.ExpPercent = 100
    $Zone.LevelCap = $false
    $Zone.KeepSkills = $false
    $Zone.TeamRestrict = $false
    $Zone.TeamSize = -1
    $Zone.MoneyRestrict = $false
    $Zone.BagRestrict = -1
    $Zone.KeepTreasure = $false
    $Zone.BagSize = -1
    $Zone.Persistent = $false
    $Zone.Rogue = 1

    return $mobs.Count
}

function Enable-CampaignExperience([object]$Zone) {
    if ($Zone.NoEXP -eq $true -or [int]$Zone.ExpPercent -le 0) {
        $Zone.NoEXP = $false
        $Zone.ExpPercent = 100
        return $true
    }
    return $false
}

function Set-ManifestEntryRules([object]$Zone, [object]$Definition) {
    if ($null -eq $Definition.Rules) { return $false }
    $rules = $Definition.Rules
    $Zone.LevelCap = [bool]$rules.levelCap
    $Zone.KeepSkills = [bool]$rules.keepSkills
    $Zone.TeamRestrict = [bool]$rules.teamRestrict
    $Zone.TeamSize = [int]$rules.teamSize
    $Zone.MoneyRestrict = [bool]$rules.moneyRestrict
    $Zone.BagRestrict = [int]$rules.bagRestrict
    $Zone.KeepTreasure = [bool]$rules.keepTreasure
    return $true
}

function Set-CampaignMoneyProgression([object]$Zone, [int]$Depth) {
    $startMin = 75 + (($Depth - 1) * 50)
    $addMin = 4 + (($Depth - 1) * 3)
    $changed = 0
    foreach ($segment in @($Zone.Segments)) {
        foreach ($step in @($segment.ZoneSteps)) {
            if ($step.'$type' -like '*MoneySpawnZoneStep*') {
                $step.StartAmount.Min = $startMin
                $step.StartAmount.Max = $startMin + 5
                $step.AddAmount.Min = $addMin
                $step.AddAmount.Max = $addMin + 4
                $changed++
            }
        }
    }
    return $changed
}

function Set-EarlyTrapBudget([object]$Zone, [int]$CampaignOrder) {
    if ($CampaignOrder -gt 3) { return 0 }
    $minimum = if ($CampaignOrder -le 1) { 0 } else { 1 }
    $maximum = if ($CampaignOrder -le 1) { 3 } else { 5 }
    $changed = 0
    foreach ($floor in @($Zone.Segments[0].Floors)) {
        foreach ($step in @($floor.GenSteps)) {
            $value = $step.Value
            if ($null -ne $value -and $value.'$type' -like '*RandomRoomSpawnStep*EffectTile*' -and
                $null -ne $value.Spawn -and $value.Spawn.'$type' -like '*ContextSpawner*EffectTile*') {
                $value.Spawn.Amount.Min = $minimum
                $value.Spawn.Amount.Max = $maximum
                $changed++
            }
        }
    }
    return $changed
}

function Set-FaultlineCompactGeneration([object]$Zone) {
    $changed = 0
    foreach ($floor in @($Zone.Segments[0].Floors)) {
        foreach ($step in @($floor.GenSteps)) {
            $value = $step.Value
            if ($null -eq $value) { continue }
            if ($value.'$type' -like '*InitGridPlanStep*') {
                $value.CellWidth = 10
                $value.CellHeight = 8
                $value.CellX = 5
                $value.CellY = 4
                $changed++
            }
            elseif ($value.'$type' -like '*GridPathBranch*') {
                foreach ($room in @($value.GenericRooms.'$values')) {
                    if ($room.Spawn.'$type' -like '*RoomGenCross*') {
                        $room.Spawn.MajorWidth.Max = 9
                        $room.Spawn.MinorWidth.Max = 4
                    }
                    elseif ($room.Spawn.'$type' -like '*RoomGenRound*') {
                        $room.Spawn.Width.Max = 8
                    }
                }
                $changed++
            }
            elseif ($value.'$type' -like '*PerlinWaterStep*') {
                $value.WaterPercent.Min = 12
                $value.WaterPercent.Max = 12
                $changed++
            }
        }
    }
    return $changed
}

function Set-MainFloorCount([object]$Zone, [int]$RegularFloorCount) {
    $floors = @($Zone.Segments[0].Floors)
    $terminal = $floors[-1]
    $regular = @($floors[0..($floors.Count - 2)])
    if ($regular.Count -ge $RegularFloorCount) { return 0 }
    $template = $regular[-1]
    $added = 0
    while ($regular.Count -lt $RegularFloorCount) {
        $regular += ($template | ConvertTo-Json -Depth 100 | ConvertFrom-Json)
        $added++
    }
    $Zone.Segments[0].Floors = @($regular) + @($terminal)
    return $added
}

function New-ZoneSummary([object]$SourceSummary, [object]$Zone, [int]$SortOrder) {
    $summary = $SourceSummary | ConvertTo-Json -Depth 100 | ConvertFrom-Json
    $summary.CountedFloors = @($Zone.Segments[0].Floors).Count
    $summary.Name = $Zone.Name | ConvertTo-Json -Depth 20 | ConvertFrom-Json
    $summary.Released = $true
    $summary.Comment = $Zone.Comment
    $summary.SortOrder = $SortOrder
    $summary.Grounds = @()

    $maps = [object[]]::new(@($Zone.Segments).Count)
    for ($segmentIndex = 0; $segmentIndex -lt @($Zone.Segments).Count; $segmentIndex++) {
        $segment = $Zone.Segments[$segmentIndex]
        if ($null -ne $segment.Floors) {
            $maps[$segmentIndex] = [object[]]@(0..(@($segment.Floors).Count - 1))
        }
        else {
            $maps[$segmentIndex] = $null
        }
    }
    $summary.Maps = $maps
    return $summary
}

function New-GenericZoneScript([string]$ZoneId, [string]$BossMap, [string]$SourceId) {
    return @"
-- Generated by tools/New-CampaignZones.ps1 from the pinned Origins zone
-- '$SourceId'.  Progression is intentionally delegated to the EOTA campaign
-- service; this module contains no Origins story or save-state callbacks.
local zone_script = {}
local ZONE_ID = '$ZoneId'
local BOSS_MAP = '$BossMap'
local CLEARED = RogueEssence.Data.GameProgress.ResultType.Cleared

function zone_script.Init(zone)
  EOTA.Run.ApplyReserveExp(zone)
  PrintInfo('[EOTA] campaign_zone_init zone=' .. ZONE_ID .. ' boss=' .. BOSS_MAP)
end

function zone_script.Rescued(zone, name, mail)
end

function zone_script.EnterSegment(zone, rescuing, segment_id, map_id)
  PrintInfo('[EOTA] campaign_segment_enter zone=' .. ZONE_ID ..
    ' segment=' .. tostring(segment_id) .. ' map=' .. tostring(map_id))
end

function zone_script.ExitSegment(zone, result, rescue, segment_id, map_id)
  PrintInfo('[EOTA] campaign_segment_exit zone=' .. ZONE_ID ..
    ' result=' .. tostring(result) .. ' segment=' .. tostring(segment_id) ..
    ' map=' .. tostring(map_id))
  -- A cleared side segment returns to the parent dungeon.  Every terminal
  -- outcome must still settle the active attempt, regardless of segment.
  if segment_id == 0 or result ~= CLEARED then
    EOTA.Run.FinishSegment(ZONE_ID, result)
  end
end

return zone_script
"@
}

$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
$quest = [IO.Path]::GetFullPath($QuestRoot)
$dumpAsset = Join-Path $upstream 'DumpAsset'
$sourceZoneDirectory = Join-Path $dumpAsset 'Data\Zone'
$sourceMapDirectory = Join-Path $dumpAsset 'Data\Map'
$zoneDirectory = Join-Path $quest 'Data\Zone'
$scriptDirectory = Join-Path $quest 'Data\Script\echoes_of_the_abyss\zone'
$destinationIndexPath = Join-Path $zoneDirectory 'index.idx'
$sourceIndexPath = Join-Path $sourceZoneDirectory 'index.idx'

if ((Get-GitCommit $upstream) -cne $expectedProductCommit) {
    throw "PMDODump is not pinned to $expectedProductCommit."
}
if ((Get-GitCommit $dumpAsset) -cne $expectedDumpAssetCommit) {
    throw "DumpAsset is not pinned to $expectedDumpAssetCommit."
}
if (-not (Test-Path -LiteralPath $destinationIndexPath -PathType Leaf)) {
    throw "Quest zone index is missing: $destinationIndexPath"
}

$sourceIndexDocument = Read-Json $sourceIndexPath
$destinationIndexDocument = Read-Json $destinationIndexPath
$generatedSummaries = [ordered]@{}
$results = @()

for ($importIndex = 0; $importIndex -lt $imports.Count; $importIndex++) {
    $definition = $imports[$importIndex]
    $sourcePath = Join-Path $sourceZoneDirectory ($definition.Source + '.json')
    $bossPath = Join-Path $sourceMapDirectory ($definition.Boss + '.rsmap')
    Assert-Hash $sourcePath $definition.SourceHash "Origins zone '$($definition.Source)'"
    Assert-Hash $bossPath $definition.BossHash "Origins boss map '$($definition.Boss)'"

    $document = Read-Json $sourcePath
    $zone = $document.Object
    if ($zone.Released -ne $true) {
        throw "Campaign source '$($definition.Source)' is not released at the pinned DumpAsset commit."
    }
    $removedSteps = Remove-ScriptDependentSteps $zone
    $removedTerminalSegments = Remove-UnreachableOriginsTerminalSegments $zone
    $scaledMobCount = 0
    if ($null -ne $definition.TargetLevel) {
        $scaledMobCount = Set-ScaledPersistentProgression $zone $definition
    }
    $appliedManifestRules = Set-ManifestEntryRules $zone $definition
    $normalizedExperience = Enable-CampaignExperience $zone
    $moneySteps = Set-CampaignMoneyProgression $zone $definition.MoneyOrder
    $trapSteps = Set-EarlyTrapBudget $zone $definition.CampaignOrder
    $generationChanges = 0
    if ($definition.Target -ceq 'eota_faultline_ridge') {
        $generationChanges = Set-FaultlineCompactGeneration $zone
    }
    $replacedTerminal = Set-CampaignBossFloor $zone $definition.Boss
    $addedFloors = 0
    if ($definition.Target -ceq 'eota_flyaway_cliffs') {
        $addedFloors = Set-MainFloorCount $zone 15
    }
    $zone.Released = $true
    $zone.GroundMaps = @()
    $derivative = if ($null -ne $definition.TargetLevel) {
        " regular enemy levels deterministically remapped to $($definition.MobLevelMin)-$($definition.MobLevelMax); persistent-party entry flags normalized;"
    }
    else { '' }
    $zone.Comment = "EOTA campaign import of Origins '$($definition.Source)' at DumpAsset $expectedDumpAssetCommit;$derivative script-dependent Origins steps removed; boss '$($definition.Boss)'."

    if (Test-ContainsScriptDependency $zone) {
        throw "Sanitization left a script-dependent event in '$($definition.Source)'."
    }
    $lastFloor = @($zone.Segments[0].Floors)[-1]
    $lastMapIds = @(Get-FloorMapIds $lastFloor)
    if ($lastFloor.'$type' -cne 'RogueEssence.LevelGen.LoadGen, RogueEssence' -or
        $lastMapIds.Count -ne 1 -or $lastMapIds[0] -cne $definition.Boss) {
        throw "The generated zone '$($definition.Target)' does not end at '$($definition.Boss)'."
    }

    $destinationZonePath = Join-Path $zoneDirectory ($definition.Target + '.json')
    $destinationScriptPath = Join-Path $scriptDirectory ($definition.Target + '\init.lua')
    Write-Json $destinationZonePath $document
    Write-Utf8NoBom $destinationScriptPath (New-GenericZoneScript $definition.Target $definition.Boss $definition.Source)

    $sourceSummary = $sourceIndexDocument.Object.PSObject.Properties[$definition.Source].Value
    if ($null -eq $sourceSummary) {
        throw "Source index entry '$($definition.Source)' is missing."
    }
    $generatedSummaries[$definition.Target] = New-ZoneSummary `
        $sourceSummary $zone (10 + $definition.CampaignOrder)
    $results += [pscustomobject]@{
        Source = $definition.Source
        Target = $definition.Target
        Floors = @($zone.Segments[0].Floors).Count
        Boss = $definition.Boss
        ReplacedTerminal = $replacedTerminal
        RemovedScriptSteps = $removedSteps
        RemovedTerminalSegments = $removedTerminalSegments
        ScaledMobCount = $scaledMobCount
        AppliedManifestRules = $appliedManifestRules
        NormalizedExperience = $normalizedExperience
        MoneySteps = $moneySteps
        TrapSteps = $trapSteps
        GenerationChanges = $generationChanges
        AddedFloors = $addedFloors
    }

    # Large late-game zone documents expand substantially under Windows
    # PowerShell 5.1. Release each document before reading the next one so a
    # normal full import remains viable on the 16 GB reference laptop.
    Remove-Variable document,zone,lastFloor,lastMapIds,sourceSummary -ErrorAction SilentlyContinue
    [GC]::Collect()
    [GC]::WaitForPendingFinalizers()
}

$entries = [ordered]@{}
foreach ($property in $destinationIndexDocument.Object.PSObject.Properties) {
    if ($property.Name -cne '$type' -and $retiredZoneIds -cnotcontains $property.Name) {
        $entries[$property.Name] = $property.Value
    }
}
foreach ($definition in $imports) {
    $entries[$definition.Target] = $generatedSummaries[$definition.Target]
}

$orderedIndex = [ordered]@{
    '$type' = $destinationIndexDocument.Object.'$type'
}
$entryNames = @($entries.Keys | Sort-Object -CaseSensitive)
foreach ($entryName in $entryNames) {
    $orderedIndex[$entryName] = $entries[$entryName]
}
$destinationIndexDocument.Object = [pscustomobject]$orderedIndex
Write-Json $destinationIndexPath $destinationIndexDocument

$results
