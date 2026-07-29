[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 120,
    [ValidateSet('', 'awaiting_intro_choice', 'field_scene', 'city_arrival',
        'team_registration', 'city_after_registration', 'skip_after_registration')]
    [string]$CheckpointOnly = ''
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$safePrefix = $runtime.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
$executable = Join-Path $runtime 'PMDC.exe'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)
$questRelative = 'MODS\Echoes_of_the_Abyss'
$ground = Join-Path $repo 'quest\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'
$script:ObservedIntroWalkedRoutes = 0

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Echohaven ground/intro spike.'
}
if (-not (Test-Path -LiteralPath $ground) -or (Get-Item -LiteralPath $ground).Length -le 0) {
    throw 'The generated Echohaven ground asset is missing or empty.'
}
& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null

function Get-OptionalHash([string]$Path) {
    if (Test-Path -LiteralPath $Path) {
        return (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash
    }
    return $null
}

function Remove-TestState {
    foreach ($relative in @("SAVE\$questRelative", "REPLAY\$questRelative", "RESCUE\$questRelative")) {
        $target = [IO.Path]::GetFullPath((Join-Path $runtime $relative))
        if (-not $target.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove test state outside '$runtime'."
        }
        if (Test-Path -LiteralPath $target) {
            Remove-Item -LiteralPath $target -Recurse -Force
        }
    }
}

function Stop-OwnedClient($Process) {
    $stoppedClient = $false
    if ($Process) {
        $Process.Refresh()
        if (-not $Process.HasExited) {
            Stop-Process -Id $Process.Id -Force
            $Process.WaitForExit()
            $stoppedClient = $true
        }
    }
    foreach ($client in @(Get-Process PMDC -ErrorAction SilentlyContinue | Where-Object {
        $_.Path -and $_.Path -ieq $executable
    })) {
        Stop-Process -Id $client.Id -Force
        $client.WaitForExit()
        $stoppedClient = $true
    }
    if ($stoppedClient) {
        # PMDO releases its audio device and log handles just after process
        # exit. Starting the next probe immediately can strand its first BGM
        # callback even though the prior process has already reported exit.
        Start-Sleep -Milliseconds 1000
    }
}

function Invoke-IntroClient(
    [ValidateSet('en', 'de')]
    [string]$Language,
    [switch]$Resume,
    [switch]$ReplayProbe,
    [ValidateSet('watch', 'skip')]
    [string]$Mode = 'watch',
    [ValidateSet('', 'awaiting_intro_choice', 'field_scene', 'city_arrival',
        'team_registration', 'city_after_registration', 'skip_after_registration')]
    [string]$StopAfter = '',
    [ValidateSet('', 'seed', 'verify')]
    [string]$LegacyTeamNameProbe = '',
    [string[]]$ExpectedMarkers
) {
    $token = [Guid]::NewGuid().ToString('N')
    $resultPath = Join-Path $runtime "LOG\eota-intro-$token.result"
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $executable
    $info.Arguments = "-dev -lang $Language -quest Echoes_of_the_Abyss"
    $info.WorkingDirectory = $runtime
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
    $info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
    $info.EnvironmentVariables['EOTA_INTRO_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_INTRO_RESULT'] = $resultPath
    foreach ($name in @('EOTA_AUTORUN_HERO', 'EOTA_AUTORUN_OUTCOME',
        'EOTA_AUTORUN_RESUME', 'EOTA_RECRUITMENT_SPIKE',
        'EOTA_INTRO_MODE', 'EOTA_INTRO_REPLAY_PROBE',
        'EOTA_AUTORUN_TEAM_NAME', 'EOTA_INTRO_STOP_AFTER',
        'EOTA_LEGACY_TEAM_NAME_PROBE')) {
        $info.EnvironmentVariables.Remove($name)
    }
    if ($Resume) {
        $info.EnvironmentVariables['EOTA_AUTORUN_RESUME'] = '1'
    } else {
        $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
        $info.EnvironmentVariables['EOTA_INTRO_MODE'] = $Mode
    }
    $info.EnvironmentVariables['EOTA_AUTORUN_TEAM_NAME'] = 'Echo'
    if ($StopAfter -ne '') {
        $info.EnvironmentVariables['EOTA_INTRO_STOP_AFTER'] = $StopAfter
    }
    if ($LegacyTeamNameProbe -ne '') {
        $info.EnvironmentVariables['EOTA_LEGACY_TEAM_NAME_PROBE'] = $LegacyTeamNameProbe
    }
    if ($ReplayProbe) {
        $info.EnvironmentVariables['EOTA_INTRO_REPLAY_PROBE'] = '1'
    }

    $logOffset = if (Test-Path -LiteralPath $logPath) {
        try { [IO.File]::ReadAllText($logPath).Length } catch [IO.IOException] { 0 }
    } else { 0 }
    $process = [Diagnostics.Process]::Start($info)
    try {
        $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
        while ([DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 500
            if (Test-Path -LiteralPath $logPath) {
                try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
                $start = $text.LastIndexOf("[EOTA] smoke_token=$token", [StringComparison]::Ordinal)
                if ($start -lt 0 -and $text.Length -ge $logOffset) { $start = $logOffset }
                if ($start -ge 0) {
                    $session = $text.Substring($start)
                    $motionMatch = [regex]::Match($session,
                        'echohaven_intro_motion_verified walked_routes_this_process=(\d+)')
                    if ($motionMatch.Success) {
                        $script:ObservedIntroWalkedRoutes = [Math]::Max(
                            $script:ObservedIntroWalkedRoutes,
                            [int]$motionMatch.Groups[1].Value)
                    }
                    if ($session.IndexOf('Exception Depth:', [StringComparison]::Ordinal) -ge 0 -or
                        $session.IndexOf('LuaScriptException', [StringComparison]::Ordinal) -ge 0) {
                        throw "Echohaven intro '$Language' client encountered an exception."
                    }
                    $allMarkers = $true
                    foreach ($marker in $ExpectedMarkers) {
                        $allMarkers = $allMarkers -and
                            $session.IndexOf($marker, [StringComparison]::Ordinal) -ge 0
                    }
                    if ($allMarkers) {
                        # Let the first ground frame loop and any pending file
                        # flush complete before this harness terminates PMDC.
                        Start-Sleep -Milliseconds 1500
                        return
                    }
                }
            }
            if (Test-Path -LiteralPath $resultPath) {
                try { $result = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { continue }
                $allResults = $true
                foreach ($marker in $ExpectedMarkers) {
                    $allResults = $allResults -and
                        $result.IndexOf($marker, [StringComparison]::Ordinal) -ge 0
                }
                if ($allResults) {
                    Start-Sleep -Milliseconds 1500
                    return
                }
            }
            $process.Refresh()
            if ($process.HasExited) { break }
        }
        throw "Echohaven intro '$Language' did not reach all expected markers."
    } finally {
        Stop-OwnedClient $process
        Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
if ($CheckpointOnly -ne '') {
    Remove-TestState
    $mode = if ($CheckpointOnly -eq 'skip_after_registration') { 'skip' } else { 'watch' }
    Invoke-IntroClient -Language en -Mode $mode -StopAfter $CheckpointOnly `
        -ExpectedMarkers "[EOTA] intro_checkpoint phase=$CheckpointOnly"
    $completedMode = if ($mode -eq 'skip') { 'skipped' } else { 'rendered' }
    $completedLines = if ($mode -eq 'skip') { 2 } else { 40 }
    $resumeMarkers = @(
        "[EOTA] echohaven_intro_probe_verified lang=en mode=$completedMode lines=$completedLines completed=true objects=true hub=true"
    )
    if ($mode -eq 'watch') {
        $resumeMarkers += '[EOTA] echohaven_intro_motion_verified'
        $resumeMarkers += 'arrival_motion=true'
    }
    Invoke-IntroClient -Language en -Resume -ExpectedMarkers $resumeMarkers
    [pscustomobject]@{ Checkpoint = $CheckpointOnly; ResumePassed = $true }
    return
}
Remove-TestState
Invoke-IntroClient -Language en -Mode watch -ReplayProbe -ExpectedMarkers @(
    '[EOTA] echohaven_intro_probe_verified lang=en mode=rendered lines=40 completed=true objects=true hub=true',
    '[EOTA] echohaven_intro_motion_verified walked_routes_this_process=3',
    '[EOTA] intro_replay_probe_verified source=watch boxes=40 walked_routes=3 flags=true economy=true unlocks=true positions=true'
)
Invoke-IntroClient -Language en -Resume -ExpectedMarkers `
    '[EOTA] echohaven_intro_probe_verified lang=en mode=skipped lines=0 completed=true objects=true hub=true'

Remove-TestState
$skipStarted = [DateTime]::UtcNow
Invoke-IntroClient -Language en -Mode skip -ExpectedMarkers @(
    '[EOTA] echohaven_intro_probe_verified lang=en mode=skipped lines=2 completed=true objects=true hub=true'
)
$skipSeconds = ([DateTime]::UtcNow - $skipStarted).TotalSeconds
if ($skipSeconds -ge 30) {
    throw "Fresh intro skip took $([Math]::Round($skipSeconds, 1)) seconds."
}
Invoke-IntroClient -Language en -Resume -ReplayProbe -ExpectedMarkers @(
    '[EOTA] echohaven_intro_probe_verified lang=en mode=skipped lines=0 completed=true objects=true hub=true',
    '[EOTA] intro_replay_probe_verified source=skip boxes=40 walked_routes=3 flags=true economy=true unlocks=true positions=true'
)

Remove-TestState
Invoke-IntroClient -Language de -Mode watch -ExpectedMarkers @(
    '[EOTA] echohaven_intro_probe_verified lang=de mode=rendered lines=40 completed=true objects=true hub=true',
    '[EOTA] echohaven_intro_motion_verified walked_routes_this_process=3'
)

Remove-TestState
Invoke-IntroClient -Language en -Mode watch -StopAfter awaiting_intro_choice -ExpectedMarkers `
    '[EOTA] intro_checkpoint phase=awaiting_intro_choice'
Invoke-IntroClient -Language en -Resume -ExpectedMarkers @(
    '[EOTA] echohaven_intro_probe_verified lang=en mode=rendered lines=40 completed=true objects=true hub=true'
)

Remove-TestState
Invoke-IntroClient -Language en -Mode skip -LegacyTeamNameProbe seed `
    -ExpectedMarkers '[EOTA] legacy_team_name_probe_seeded blank=true flags=true'
Invoke-IntroClient -Language en -Resume -LegacyTeamNameProbe verify `
    -ExpectedMarkers '[EOTA] legacy_team_name_probe_verified name=Echo flags=true starter_unchanged=true'

Remove-TestState
Invoke-IntroClient -Language en -Mode watch -StopAfter field_scene -ExpectedMarkers `
    '[EOTA] intro_checkpoint phase=field_scene'
Invoke-IntroClient -Language en -Resume -ExpectedMarkers @(
    '[EOTA] echohaven_intro_probe_verified lang=en mode=rendered lines=40 completed=true objects=true hub=true'
)

foreach ($checkpoint in @('city_arrival', 'team_registration',
        'city_after_registration')) {
    Remove-TestState
    Invoke-IntroClient -Language en -Mode watch -StopAfter $checkpoint `
        -ExpectedMarkers "[EOTA] intro_checkpoint phase=$checkpoint"
    Invoke-IntroClient -Language en -Resume -ExpectedMarkers @(
        '[EOTA] echohaven_intro_probe_verified lang=en mode=rendered lines=40 completed=true objects=true hub=true',
        '[EOTA] echohaven_intro_motion_verified',
        'arrival_motion=true'
    )
}

Remove-TestState
Invoke-IntroClient -Language en -Mode skip -StopAfter skip_after_registration `
    -ExpectedMarkers '[EOTA] intro_checkpoint phase=skip_after_registration'
Invoke-IntroClient -Language en -Resume -ExpectedMarkers @(
    '[EOTA] echohaven_intro_probe_verified lang=en mode=skipped lines=2 completed=true objects=true hub=true'
)

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the Echohaven ground/intro spike.'
}
if ($script:ObservedIntroWalkedRoutes -ne 3) {
    throw "The uninterrupted intro executed $script:ObservedIntroWalkedRoutes routes instead of 3."
}

[pscustomobject]@{
    Zone = 'eota_echohaven'
    Ground = 'eota_echohaven.rsground'
    Size = '46x32 gameplay tiles (138x96 tex units)'
    Entry = 'entrance'
    GroundObjects = 'Abyss_Gate,Team_House_Entrance,Post_Office,Kecleon_Stall,Recruitment_Focus,Timburr_Site,Bank_Service,Storage_Service,Training_Service,Audino_Service,Cafe_Service,Bidoof_Service,Noctowl_Service,Klefki_Service,Kirlia_Service,Croagunk_Service,Combee_Service,Porygon2_Service,Makuhita_Service,West_Expedition_Exit,North_Expedition_Exit,East_Expedition_Exit,EOTA_Hub_Layout_V10,Noctowl_Board,Klefki_Chest'
    GroundCharacters = 'Xatu,Kecleon,Timburr,Duskull,Kangaskhan,Electivire,Chatot,Audino,Spinda,Bidoof,Noctowl,Klefki,Kirlia,Croagunk,Combee,Porygon2,Makuhita,Visitor_Sentret,Visitor_Rattata,Visitor_Zigzagoon,Builder_Machop,Builder_Geodude,Builder_Diglett,Garden_Budew,Garden_Bellossom,Garden_Sunflora,Resident_Marill,Resident_Skitty,Resident_Togetic'
    EnglishResources = $true
    GermanResources = $true
    DialoguesActuallyRendered = $true
    WalkedRoutes = $script:ObservedIntroWalkedRoutes
    IntroAutoDismissScoped = $true
    IntroExactlyOnce = $true
    StarterThenIntroChoice = $true
    SkipAnchors = 2
    SkipSeconds = [Math]::Round($skipSeconds, 1)
    SkipUnder30Seconds = $true
    RestartAfterStarterCheckpoint = $true
    RestartAfterModeCheckpoint = $true
    RestartAfterClearingCheckpoint = $true
    RestartAtTeamRegistration = $true
    RestartAfterTeamRegistration = $true
    RestartAfterSkipRegistration = $true
    LegacyBlankTeamNameBackfilled = $true
    ReplayAfterWatchNeutral = $true
    ReplayAfterSkipNeutral = $true
    BaseSaveUnchanged = $true
}
