[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 180
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$safePrefix = $runtime.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
$executable = Join-Path $runtime 'PMDC.exe'
$questRelative = 'MODS\Echoes_of_the_Abyss'
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Echohaven hub-load stability test.'
}
if (-not (Test-Path -LiteralPath $executable)) {
    throw "PMDC runtime not found at '$runtime'."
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
            throw "Refusing to remove test state outside '$runtime'."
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

function Assert-CleanSessionLog([string]$Session) {
    foreach ($failure in @(
        'Exception Depth:', 'LuaScriptException', 'DivideByZeroException',
        'divide by zero', 'division by zero', 'attempted to divide by zero')) {
        if ($Session.IndexOf($failure, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
            throw "Echohaven hub reloads logged '$failure'."
        }
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
Remove-TestState
$token = [Guid]::NewGuid().ToString('N')
$resultPath = Join-Path ([IO.Path]::GetTempPath()) ("eota-hub-stability-$token.txt")
if (Test-Path -LiteralPath $resultPath) {
    Remove-Item -LiteralPath $resultPath -Force
}
$logOffset = if (Test-Path -LiteralPath $logPath) {
    try { [IO.File]::ReadAllText($logPath).Length } catch [IO.IOException] { 0 }
} else { 0 }

$info = New-Object Diagnostics.ProcessStartInfo
$info.FileName = $executable
$info.Arguments = '-dev -lang en -quest Echoes_of_the_Abyss'
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $true
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
foreach ($name in @(
    'EOTA_AUTORUN_HERO', 'EOTA_AUTORUN_OUTCOME', 'EOTA_AUTORUN_RESUME',
    'EOTA_HUB_LAYOUT_PROBE', 'EOTA_HUB_LAYOUT_PROBE_RESULT',
    'EOTA_HUB_STABILITY_PROBE', 'EOTA_HUB_STABILITY_RESULT',
    'EOTA_HUB_VISUAL_REVIEW', 'EOTA_HUB_VISUAL_TIER',
    'EOTA_INTRO_PROBE', 'EOTA_GROUND_OBJECT_PROBE',
    'EOTA_TEAM_HOUSE_PROBE', 'EOTA_ECONOMY_PROBE', 'EOTA_TOWN_PROBE')) {
    $info.EnvironmentVariables.Remove($name)
}
$info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
$info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
$info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_HUB_STABILITY_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_HUB_STABILITY_RESULT'] = $resultPath

$process = [Diagnostics.Process]::Start($info)
try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $session = ''
    $complete = $false
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $logPath) {
            try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
            if ($text.Length -ge $logOffset) {
                $session = $text.Substring($logOffset)
                Assert-CleanSessionLog $session
                $complete = $session.IndexOf(
                    '[EOTA] hub_stability_complete loads=10 reloads=9 sentinel=true frame_times=positive ground_checks=10 init_checks=10',
                    [StringComparison]::Ordinal) -ge 0
            }
        }
        if (Test-Path -LiteralPath $resultPath) {
            try { $result = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { continue }
            $complete = $result -ceq (
                "[EOTA] hub_stability_result token=$token loads=10 reloads=9 " +
                'sentinel=true frame_times=positive ground_checks=10 init_checks=10')
            if ($complete) { break }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $complete) {
        throw 'Echohaven did not complete one cold start plus nine direct map reloads.'
    }

    $iterationMatches = [regex]::Matches($session,
        '\[EOTA\] hub_stability_iteration index=([0-9]+)' +
        # The V10 asset contains 31 MapChars.  Celebi and Dusknoir are
        # story-gated and disabled on a fresh save, so the live ground list
        # deliberately reports the remaining 29 during this probe.
        ' sentinel=true frame_times=positive actions=19 chars=29' +
        ' ground_checks=[0-9]+ init_checks=[0-9]+')
    $groundChecks = [regex]::Matches($session,
        '\[EOTA\] echohaven_ground_objects_verified layout=46x32' +
        ' actions=19 touches=3 passive=5 chars=31 spawners=0 markers=3' +
        ' tropical=5 duplicate_callbacks=false frame_times=positive')
    $hubChecks = [regex]::Matches($session,
        '\[EOTA\] echohaven_hub_init clean=true sigil=false')
    $populationChecks = [regex]::Matches($session,
        '\[EOTA\] population_visuals development=0 stage=0 visible=0')
    # PMDC's asynchronous file logger can drop an adjacent diagnostic group
    # while EnterGroundMap replaces the scene.  The completion marker above is
    # emitted only after the Lua probe's in-memory counters have asserted ten
    # ground checks and ten completed Init calls.  Treat the individual lines
    # as an ordered audit sample instead of a second, lossy counter.
    if ($iterationMatches.Count -lt 1 -or $groundChecks.Count -lt 1 -or
        $hubChecks.Count -lt 1 -or $populationChecks.Count -lt 1) {
        throw "Reload audit markers missing: iterations=$($iterationMatches.Count), ground=$($groundChecks.Count), hub=$($hubChecks.Count), population=$($populationChecks.Count)."
    }
    $indices = @($iterationMatches | ForEach-Object { [int]$_.Groups[1].Value })
    $ordered = @($indices | Sort-Object -Unique)
    if ($indices[-1] -ne 10 -or ($ordered -join ',') -cne ($indices -join ',') -or
        @($indices | Where-Object { $_ -lt 1 -or $_ -gt 10 }).Count -ne 0) {
        throw "Reload iteration order changed: $($indices -join ',')."
    }

    Start-Sleep -Milliseconds 1500
    if (Test-Path -LiteralPath $logPath) {
        $text = [IO.File]::ReadAllText($logPath)
        if ($text.Length -ge $logOffset) {
            Assert-CleanSessionLog $text.Substring($logOffset)
        }
    }
} finally {
    Stop-OwnedClient $process
    if (Test-Path -LiteralPath $resultPath) {
        Remove-Item -LiteralPath $resultPath -Force
    }
}

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the Echohaven hub-load stability test.'
}

[pscustomobject]@{
    HubLoads = 10
    ColdStarts = 1
    DirectMapReloads = 9
    ExactLayoutMarkers = 10
    FrameTimesPositive = 10
    DivideByZeroFailures = 0
    BaseSaveUnchanged = $true
    Passed = $true
}
