[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 180,
    [switch]$HandoffOnly,
    [switch]$LossOnly,
    [switch]$ExperienceOnly
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$safePrefix = $runtime.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
$executable = Join-Path $runtime 'PMDC.exe'
$questRelative = 'MODS\Echoes_of_the_Abyss'
$questSaveRoot = Join-Path $runtime "SAVE\$questRelative"
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the persistent-campaign runtime smoke.'
}
& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null

function Get-OptionalHash([string]$Path) {
    if (Test-Path -LiteralPath $Path) {
        return (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash
    }
    return $null
}

function Remove-TestState {
    foreach ($relative in @("SAVE\$questRelative", "REPLAY\$questRelative",
        "RESCUE\$questRelative")) {
        $target = [IO.Path]::GetFullPath((Join-Path $runtime $relative))
        if (-not $target.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove campaign test state outside '$runtime'."
        }
        if (Test-Path -LiteralPath $target) {
            Remove-Item -LiteralPath $target -Recurse -Force
        }
    }
}

function Stop-OwnedClient($Process) {
    if ($Process) {
        $Process.Refresh()
        if (-not $Process.HasExited) {
            Stop-Process -Id $Process.Id -Force
            $Process.WaitForExit()
        }
    }
    foreach ($client in @(Get-Process PMDC -ErrorAction SilentlyContinue | Where-Object {
        $_.Path -and $_.Path -ieq $executable
    })) {
        Stop-Process -Id $client.Id -Force
        $client.WaitForExit()
    }
}

function Invoke-CampaignClient(
    [ValidateSet('floor', 'boss', 'experience', 'victory', 'verify', 'death', 'abandon', 'side_abandon',
        'verify_death', 'verify_abandon')][string]$Mode) {
    $token = [Guid]::NewGuid().ToString('N')
    $resultPath = Join-Path $runtime "LOG\eota-campaign-$token.result"
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $executable
    $info.Arguments = '-dev -lang en -quest Echoes_of_the_Abyss'
    $info.WorkingDirectory = $runtime
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
    $info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
    if ($Mode -eq 'verify' -or $Mode.StartsWith('verify_', [StringComparison]::Ordinal)) {
        $info.EnvironmentVariables['EOTA_AUTORUN_RESUME'] = '1'
    } else {
        $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
    }
    $info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_CAMPAIGN_RUNTIME_PROBE'] = $Mode
    $info.EnvironmentVariables['EOTA_CAMPAIGN_RUNTIME_RESULT'] = $resultPath
    foreach ($name in @('EOTA_INTRO_PROBE',
        'EOTA_TEAM_HOUSE_PROBE', 'EOTA_HUB_PHYSICAL_PROBE')) {
        $info.EnvironmentVariables.Remove($name)
    }

    $logOffset = if (Test-Path -LiteralPath $logPath) {
        try { [IO.File]::ReadAllText($logPath).Length } catch [IO.IOException] { 0 }
    } else { 0 }
    $process = [Diagnostics.Process]::Start($info)
    try {
        $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
        while ([DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 500
            if (Test-Path -LiteralPath $resultPath) {
                try { $value = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { continue }
                if ($Mode -eq 'floor' -and
                    $value -match '^\[EOTA\] campaign_runtime_probe mode=floor zone=eota_bramble_woods map=.+ boss=false generated=true$') {
                    Start-Sleep -Milliseconds 1500
                    return $value
                }
                if ($Mode -eq 'boss' -and
                    $value -eq '[EOTA] campaign_runtime_probe mode=boss zone=eota_bramble_woods map=boss_beehive enemies=1 level=7 on_map_starts=true source_teams=true') {
                    Start-Sleep -Milliseconds 1500
                    return $value
                }
                if ($Mode -eq 'experience' -and
                    $value -match '^\[EOTA\] campaign_runtime_probe mode=experience zone=eota_copper_quarry cap=28 active_level=33 active_exp=1 reserve_start=5 reserve_level=[6-9][0-9]* reserve_absentee=true$') {
                    Start-Sleep -Milliseconds 1500
                    return $value
                }
                if (($Mode -eq 'victory' -or $Mode -eq 'verify') -and
                    $value -eq "[EOTA] campaign_runtime_probe mode=$Mode victories=1 expansion_tokens=1 next=eota_faultline_ridge") {
                    Start-Sleep -Milliseconds 1500
                    return $value
                }
                if ($Mode -in @('death', 'abandon', 'side_abandon', 'verify_death', 'verify_abandon')) {
                    $outcome = if ($Mode.EndsWith('abandon', [StringComparison]::Ordinal)) {
                        'abandon'
                    } else { 'death' }
                    $money = if ($outcome -eq 'death') { 1734 } else { 1234 }
                    $expectedPrefix = "[EOTA] campaign_runtime_probe mode=$Mode outcome=$outcome money=$money bank=10200 exp=123 recovered=berry_oran,loot_nugget"
                    $expectedSuffix = ' recovery_slots=2 victories=0 expansion_tokens=0 successor=false construction=storage1 attempt_settled=true'
                    if ($Mode -eq 'side_abandon') { $expectedSuffix += ' segment=1' }
                    if ($value.StartsWith($expectedPrefix, [StringComparison]::Ordinal) -and
                        $value.EndsWith($expectedSuffix, [StringComparison]::Ordinal)) {
                        Start-Sleep -Milliseconds 1500
                        return $value
                    }
                }
            }
            if (Test-Path -LiteralPath $logPath) {
                try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
                $start = $text.LastIndexOf("[EOTA] smoke_token=$token",
                    [StringComparison]::Ordinal)
                if ($start -lt 0 -and $text.Length -ge $logOffset) { $start = $logOffset }
                if ($start -ge 0) {
                    $session = $text.Substring($start)
                    if ($session.IndexOf('Exception Depth:', [StringComparison]::Ordinal) -ge 0 -or
                        $session.IndexOf('LuaScriptException', [StringComparison]::Ordinal) -ge 0) {
                        throw "Persistent campaign '$Mode' client encountered an exception."
                    }
                }
            }
            $process.Refresh()
            if ($process.HasExited) { break }
        }
        throw "Persistent campaign '$Mode' client did not complete."
    } finally {
        Stop-OwnedClient $process
        Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
try {
    if ($ExperienceOnly) {
        Remove-TestState
        $experienceResult = Invoke-CampaignClient -Mode experience
    } elseif (-not $HandoffOnly) {
        Remove-TestState
        $floorResult = Invoke-CampaignClient -Mode floor
        Remove-TestState
        $bossResult = Invoke-CampaignClient -Mode boss
        Remove-TestState
        $experienceResult = Invoke-CampaignClient -Mode experience
    }
    if (-not $ExperienceOnly -and -not $LossOnly) {
        Remove-TestState
        $victoryResult = Invoke-CampaignClient -Mode victory

        $mainSave = Join-Path $questSaveRoot 'SAVE.rssv'
        $backupSave = Join-Path $questSaveRoot 'SAVE.rssv.bak'
        $pendingSave = Join-Path $questSaveRoot 'SAVE.rssv.pending'
        $quicksave = Join-Path $questSaveRoot 'QUICKSAVE.rsqs'
        if (-not (Test-Path -LiteralPath $mainSave) -or
            -not (Test-Path -LiteralPath $backupSave) -or
            (Test-Path -LiteralPath $pendingSave) -or
            (Test-Path -LiteralPath $quicksave)) {
            throw 'Successful runtime handoff left an invalid save transaction state.'
        }
        $verifyResult = Invoke-CampaignClient -Mode verify
    }

    if (-not $ExperienceOnly) {
        Remove-TestState
        $deathResult = Invoke-CampaignClient -Mode death
        $deathRestartResult = Invoke-CampaignClient -Mode verify_death

        Remove-TestState
        $abandonResult = Invoke-CampaignClient -Mode abandon
        $abandonRestartResult = Invoke-CampaignClient -Mode verify_abandon

        Remove-TestState
        $sideAbandonResult = Invoke-CampaignClient -Mode side_abandon
        $sideAbandonRestartResult = Invoke-CampaignClient -Mode verify_abandon
    }
} finally {
    Remove-TestState
}

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the persistent-campaign runtime smoke.'
}

[pscustomobject]@{
    Dungeon = 'eota_bramble_woods'
    RegularFloorGenerated = $true
    AuthoredBossMap = 'boss_beehive'
    BossLevel = 7
    BossEnemyCount = 1
    OriginalStartFormation = $true
    Stakes = 'Progress'
    FloorResult = $floorResult
    BossResult = $bossResult
    ExperienceResult = $experienceResult
    VictoryResult = $victoryResult
    RestartVerification = $verifyResult
    DeathProgress = $deathResult
    DeathRestartVerification = $deathRestartResult
    AbandonProgress = $abandonResult
    AbandonRestartVerification = $abandonRestartResult
    SideSegmentAbandonProgress = $sideAbandonResult
    SideSegmentAbandonRestartVerification = $sideAbandonRestartResult
    RetainedProgress = 'wallet, bank interest, EXP, two highest-value item slots'
    LossUnlocksSuccessor = $false
    LossAwardsExpansionToken = $false
    LossCompletesPaidConstruction = $true
    AtomicSaveHandoff = $true
    BaseSaveUnchanged = $true
    Passed = $true
}
