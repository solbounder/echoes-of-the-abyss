[CmdletBinding()]
param(
    [ValidateSet('Fast', 'Runtime')]
    [string]$Profile = 'Fast',
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe',
    [string]$OfficialRuntimeExecutable = 'C:\src\pmd-eota\official-v0.8.12-audit\pmdc-extract\PMDO\PMDO.exe',
    [int]$TimeoutSeconds = 180,
    [switch]$SkipReleasePackaging
)

$ErrorActionPreference = 'Stop'
$toolRoot = $PSScriptRoot
$results = @()

function Invoke-EotaCheck([string]$Name, [scriptblock]$Action) {
    $started = [DateTime]::UtcNow
    try {
        & $Action | Out-Host
        $script:results += [pscustomobject]@{
            Check = $Name
            Status = 'passed'
            Seconds = [Math]::Round((([DateTime]::UtcNow - $started).TotalSeconds), 1)
        }
    } catch {
        $script:results += [pscustomobject]@{
            Check = $Name
            Status = 'failed'
            Seconds = [Math]::Round((([DateTime]::UtcNow - $started).TotalSeconds), 1)
        }
        throw "Verification failed in $Name`n$($_.Exception.Message)"
    }
}

# This is the only active verification inventory. Retired v2 seeded-run,
# per-floor reward, relic, provision, settlement-production, and rebalance
# probes are intentionally absent.
$fastChecks = @(
    @{ Name = 'public identity pre-rewrite'; Action = {
        & (Join-Path $toolRoot 'Test-PublicIdentity.ps1') -SkipHistory
    } },
    @{ Name = 'portable RogueEssence patch series'; Action = {
        & (Join-Path $toolRoot 'Test-RogueEssencePatchSeries.ps1') `
            -UpstreamRoot $UpstreamRoot
    } },
    @{ Name = 'EOTA-only runtime profile'; Action = {
        & (Join-Path $toolRoot 'Test-RuntimeProfiles.ps1')
    } },
    @{ Name = 'runtime profile reproducibility contracts'; Action = {
        & (Join-Path $toolRoot 'Test-RuntimeProfileReproducibility.ps1')
    } },
    @{ Name = 'integrated widescreen sidebar contracts'; Action = {
        & (Join-Path $toolRoot 'Test-WidescreenSidebar.ps1')
    } },
    @{ Name = 'EOTA sidebar objective'; Action = {
        & (Join-Path $toolRoot 'Test-SidebarObjectiveStatic.ps1')
    } },
    @{ Name = 'engine input and audio regression'; Action = {
        & (Join-Path $toolRoot 'Test-EngineInputAudioPatch.ps1') `
            -UpstreamRoot $UpstreamRoot
    } },
    @{ Name = 'assembly management and ground leader patch'; Action = {
        & (Join-Path $toolRoot 'Test-AssemblyManagementPatch.ps1')
    } },
    @{ Name = 'engine save transaction'; Action = {
        & (Join-Path $toolRoot 'Test-EngineSaveTransaction.ps1') `
            -UpstreamRoot $UpstreamRoot -Dotnet $DotNet -SkipEngineBuild
    } },
    @{ Name = 'Quest New Game engine patch'; Action = {
        & (Join-Path $toolRoot 'Test-QuestNewGamePatch.ps1') `
            -UpstreamRoot $UpstreamRoot
    } },
    @{ Name = 'quest skeleton'; Action = {
        & (Join-Path $toolRoot 'Test-QuestSkeleton.ps1')
    } },
    @{ Name = 'persistent campaign contracts'; Action = {
        & (Join-Path $toolRoot 'Test-PersistentCampaignStatic.ps1')
    } },
    @{ Name = 'story logic'; Action = {
        & (Join-Path $toolRoot 'Test-StoryLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'story static contracts'; Action = {
        & (Join-Path $toolRoot 'Test-StoryStatic.ps1')
    } },
    @{ Name = 'Intro state and migration'; Action = {
        & (Join-Path $toolRoot 'Test-IntroState.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'Intro rework static contracts'; Action = {
        & (Join-Path $toolRoot 'Test-IntroReworkStatic.ps1')
    } },
    @{ Name = 'campaign zone imports'; Action = {
        & (Join-Path $toolRoot 'Test-CampaignZoneImports.ps1') -UpstreamRoot $UpstreamRoot
    } },
    @{ Name = 'campaign balance contracts'; Action = {
        & (Join-Path $toolRoot 'Test-CampaignBalance.ps1')
    } },
    @{ Name = 'Abyss route manifest'; Action = {
        & (Join-Path $toolRoot 'Test-AbyssRouteManifest.ps1')
    } },
    @{ Name = 'Abyss map, secrets and challenge contracts'; Action = {
        & (Join-Path $toolRoot 'Test-AbyssMapStatic.ps1')
    } },
    @{ Name = 'Noctowl secret route transactions'; Action = {
        & (Join-Path $toolRoot 'Test-SecretRoutesLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'native Friend Areas'; Action = {
        & (Join-Path $toolRoot 'Test-FriendAreas.ps1')
    } },
    @{ Name = 'side-segment terminal exits'; Action = {
        & (Join-Path $toolRoot 'Test-SideSegmentExitLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
        & (Join-Path $toolRoot 'Test-SideReturnLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'early boss map'; Action = {
        & (Join-Path $toolRoot 'Test-EarlyBossMap.ps1') -UpstreamRoot $UpstreamRoot
    } },
    @{ Name = 'accessible secret-room map'; Action = {
        & (Join-Path $toolRoot 'Test-AccessibleSecretMap.ps1') -UpstreamRoot $UpstreamRoot
    } },
    @{ Name = 'schema v11 and legacy boundary'; Action = {
        & (Join-Path $toolRoot 'Test-StateV3Static.ps1')
    } },
    @{ Name = 'schema v11 recruitment migration'; Action = {
        & (Join-Path $toolRoot 'Test-RecruitmentMigrationV11.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'schema v11 Audino reserve EXP migration'; Action = {
        & (Join-Path $toolRoot 'Test-StateV6AudinoMigration.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'schema v11 economy logic'; Action = {
        & (Join-Path $toolRoot 'Test-EconomyLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'construction logic'; Action = {
        & (Join-Path $toolRoot 'Test-ConstructionLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'schema v11 mission migration'; Action = {
        & (Join-Path $toolRoot 'Test-StateV8MissionsMigration.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'Noctowl mission board'; Action = {
        & (Join-Path $toolRoot 'Test-MissionsLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
        & (Join-Path $toolRoot 'Test-MissionPreferences.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'DX-style Awakening logic'; Action = {
        & (Join-Path $toolRoot 'Test-AwakeningLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'Awakening item, status and route contracts'; Action = {
        & (Join-Path $toolRoot 'Test-AwakeningStatic.ps1') `
            -RuntimeRoot $RuntimeRoot
    } },
    @{ Name = 'pinned SpriteCollab Mega packs'; Action = {
        & (Join-Path $toolRoot 'Test-AwakeningSprites.ps1') `
            -RuntimeRoot $RuntimeRoot
    } },
    @{ Name = 'Noctowl mission UI and Abyss letter'; Action = {
        & (Join-Path $toolRoot 'Test-MissionUiStatic.ps1')
    } },
    @{ Name = 'playtest combat, IQ and mission guards'; Action = {
        & (Join-Path $toolRoot 'Test-PlaytestRulesStatic.ps1')
        & (Join-Path $toolRoot 'Test-CombatRulesLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
        & (Join-Path $toolRoot 'Test-IqLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
        & (Join-Path $toolRoot 'Test-SpecialSkillEffects.ps1')
        & (Join-Path $toolRoot 'Test-StateV10SpecialSkillsMigration.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
        & (Join-Path $toolRoot 'Test-SpecialSkillRuntimeContracts.ps1')
    } },
    @{ Name = 'simplified evolution rules'; Action = {
        & (Join-Path $toolRoot 'Test-EvolutionRules.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'evolution menu and white-flash scene'; Action = {
        & (Join-Path $toolRoot 'Test-EvolutionUiStatic.ps1')
    } },
    @{ Name = 'boss level cap'; Action = {
        & (Join-Path $toolRoot 'Test-LevelCapLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'central combat EXP lifecycle'; Action = {
        & (Join-Path $toolRoot 'Test-ExperienceLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'loss item salvage'; Action = {
        & (Join-Path $toolRoot 'Test-SalvageLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'attempt and construction settlement'; Action = {
        & (Join-Path $toolRoot 'Test-AttemptConstructionLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'P5 facility contracts'; Action = {
        & (Join-Path $toolRoot 'Test-P5FacilityLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'P6 population contracts'; Action = {
        & (Join-Path $toolRoot 'Test-P6PopulationLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'facility upgrade menu logic'; Action = {
        & (Join-Path $toolRoot 'Test-FacilityUpgradeMenuLogic.ps1') `
            -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'recruitment transaction'; Action = {
        & (Join-Path $toolRoot 'Test-RecruitmentStatic.ps1')
        & (Join-Path $toolRoot 'Test-XatuGachaEnginePatch.ps1')
    } },
    @{ Name = 'recruitment catalog'; Action = {
        & (Join-Path $toolRoot 'Test-RecruitmentCatalog.ps1') -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'native Kecleon shop'; Action = {
        & (Join-Path $toolRoot 'Test-NativeShopStatic.ps1')
    } },
    @{ Name = 'dialogue presentation'; Action = {
        & (Join-Path $toolRoot 'Test-DialoguePresentation.ps1')
    } },
    @{ Name = 'Electivire training skills'; Action = {
        & (Join-Path $toolRoot 'Test-ElectivireTrainingSkills.ps1')
    } },
    @{ Name = 'town upgrades and facilities'; Action = {
        & (Join-Path $toolRoot 'Test-TownFacilitiesStatic.ps1')
    } },
    @{ Name = 'storage capacity engine patch'; Action = {
        & (Join-Path $toolRoot 'Test-StorageCapacityPatch.ps1') -UpstreamRoot $UpstreamRoot
    } },
    @{ Name = 'Echohaven production hub'; Action = {
        & (Join-Path $toolRoot 'Test-EchohavenHubStatic.ps1')
    } },
    @{ Name = 'Echohaven ground structure'; Action = {
        & (Join-Path $toolRoot 'Test-EchohavenGroundStructure.ps1') -UpstreamRoot $UpstreamRoot -DotNet $DotNet
    } },
    @{ Name = 'Echohaven interiors'; Action = {
        & (Join-Path $toolRoot 'Test-EchohavenInteriors.ps1') -DotNet $DotNet
    } },
    @{ Name = 'Echohaven editor workflow'; Action = {
        & (Join-Path $toolRoot 'Test-EchohavenEditorWorkflow.ps1')
    } },
    @{ Name = 'Echohaven deterministic import'; Action = {
        & (Join-Path $toolRoot 'Test-EchohavenGroundDeterminism.ps1') `
            -RuntimeRoot $RuntimeRoot -UpstreamRoot $UpstreamRoot -TimeoutSeconds $TimeoutSeconds
    } },
    @{ Name = 'hub visual review tooling'; Action = {
        & (Join-Path $toolRoot 'Test-HubVisualReviewTooling.ps1')
    } },
    @{ Name = 'quest package'; Action = {
        & (Join-Path $toolRoot 'Test-QuestPackage.ps1')
    } },
    @{ Name = 'release packages'; Action = {
        & (Join-Path $toolRoot 'Test-ReleasePackages.ps1') `
            -RuntimeExecutable (Join-Path $RuntimeRoot 'PMDO-EOTA.exe') -UpstreamRoot $UpstreamRoot
    } },
    @{ Name = 'public release snapshot'; Action = {
        & (Join-Path $toolRoot 'Test-PublicReleaseSnapshot.ps1') `
            -RuntimeExecutable (Join-Path $RuntimeRoot 'PMDO-EOTA.exe') `
            -RuntimeAttestation (Join-Path $RuntimeRoot 'EOTA-runtime-attestation.json') `
            -UpstreamRoot $UpstreamRoot
    } }
)

if ($SkipReleasePackaging) {
    $fastChecks = @($fastChecks | Where-Object {
        $_.Name -notin @('release packages', 'public release snapshot')
    })
}

foreach ($check in $fastChecks) {
    Invoke-EotaCheck $check.Name $check.Action
}

if ($Profile -eq 'Runtime') {
    if (Get-Process PMDC -ErrorAction SilentlyContinue) {
        throw 'Close PMDC before running the Runtime verification profile.'
    }
    $runtimeChecks = @(
        @{ Name = 'stock PMDO runtime-contract rejection'; Action = {
            & (Join-Path $toolRoot 'Test-RuntimeContractMismatch.ps1') `
                -OfficialExecutable $OfficialRuntimeExecutable -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'story runtime'; Action = {
            & (Join-Path $toolRoot 'Test-StoryRuntime.ps1') `
                -UpstreamRoot $UpstreamRoot -DotNet $DotNet
        } },
        @{ Name = 'story engine runtime'; Action = {
            & (Join-Path $toolRoot 'Test-StoryEngineRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'story boss runtime'; Action = {
            & (Join-Path $toolRoot 'Test-StoryBossRuntime.ps1') `
                -UpstreamRoot $UpstreamRoot -DotNet $DotNet
        } },
        @{ Name = 'persistent campaign runtime'; Action = {
            & (Join-Path $toolRoot 'Test-PersistentCampaignRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Abyss map engine load'; Action = {
            & (Join-Path $toolRoot 'Test-AbyssMapRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'mission board and evolution runtime'; Action = {
            & (Join-Path $toolRoot 'Test-MissionEvolutionRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Awakening engine lifecycle'; Action = {
            & (Join-Path $toolRoot 'Test-AwakeningRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Echohaven intro'; Action = {
            & (Join-Path $toolRoot 'Test-EchohavenGroundIntro.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'solo starter selection'; Action = {
            & (Join-Path $toolRoot 'Test-StarterSelectionRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Quest New Game runtime menu'; Action = {
            & (Join-Path $toolRoot 'Test-QuestNewGameRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'native Quest New Game flow'; Action = {
            & (Join-Path $toolRoot 'Test-NativeNewGame.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Echohaven hub load'; Action = {
            & (Join-Path $toolRoot 'Test-EchohavenHub.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Xatu gacha presentation'; Action = {
            & (Join-Path $toolRoot 'Test-XatuGachaRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Echohaven layout migration'; Action = {
            & (Join-Path $toolRoot 'Test-HubLayoutMigration.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Echohaven ten-load stability'; Action = {
            & (Join-Path $toolRoot 'Test-HubLoadStability.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Echohaven physical acceptance'; Action = {
            & (Join-Path $toolRoot 'Test-HubPhysicalAcceptance.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } },
        @{ Name = 'Echohaven hub polish'; Action = {
            & (Join-Path $toolRoot 'Test-HubPolishRuntime.ps1') `
                -RuntimeRoot $RuntimeRoot -TimeoutSeconds $TimeoutSeconds
        } }
    )
    foreach ($check in $runtimeChecks) {
        Invoke-EotaCheck $check.Name $check.Action
    }
}

[pscustomobject]@{
    Profile = $Profile
    Passed = @($results | Where-Object Status -eq 'passed').Count
    Failed = @($results | Where-Object Status -eq 'failed').Count
    Checks = $results
}
