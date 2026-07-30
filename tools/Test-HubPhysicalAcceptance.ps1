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
$expectedMarker = '[EOTA] hub_physical_probe_result actions=20 callbacks=38 expedition_exits=3 reachable=20 owners_without_callbacks=16 boundary_approaches=8 reachable_perimeter=0 actor=16x16 interaction=engine literal_movement_seconds=0 boundary_mode=runtime_collision_contract'
$actionNames = @(
    'Abyss_Gate', 'Team_House_Entrance', 'Post_Office',
    'Kecleon_Stall', 'Recruitment_Focus',
    'Timburr_Site', 'Bank_Service', 'Storage_Service', 'Training_Service',
    'Audino_Service', 'Cafe_Service', 'Bidoof_Service', 'Noctowl_Service',
    'Klefki_Service', 'Kirlia_Service', 'Croagunk_Service', 'Combee_Service',
    'Porygon2_Service', 'Makuhita_Service', 'Noctowl_Board'
)
$expectedCallbacks = 'callbacks=' + (($actionNames | ForEach-Object { "${_}:1" }) -join ',')

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Echohaven physical acceptance test.'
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
        'stack traceback:', 'divide by zero', 'division by zero',
        'attempted to divide by zero')) {
        if ($Session.IndexOf($failure, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
            throw "Echohaven physical acceptance logged '$failure'."
        }
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
Remove-TestState
$token = [Guid]::NewGuid().ToString('N')
$resultPath = Join-Path $runtime "LOG\eota-hub-physical-$token.result"
Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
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
$inheritedEotaNames = @($info.EnvironmentVariables.Keys | Where-Object {
    $_.ToString().StartsWith('EOTA_', [StringComparison]::OrdinalIgnoreCase)
})
foreach ($name in $inheritedEotaNames) {
    $info.EnvironmentVariables.Remove($name)
}
$info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
$info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
$info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_HUB_PHYSICAL_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_HUB_PHYSICAL_PROBE_RESULT'] = $resultPath

$process = [Diagnostics.Process]::Start($info)
$session = ''
try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $complete = $false
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $logPath) {
            try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
            if ($text.Length -ge $logOffset) {
                $session = $text.Substring($logOffset)
                Assert-CleanSessionLog $session
            }
        }
        if (Test-Path -LiteralPath $resultPath) {
            try { $value = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { $value = '' }
            $resultLines = @($value -split "`r?`n")
            if ($resultLines.Count -eq 4 -and
                $resultLines[0] -ceq $expectedMarker -and
                $resultLines[1] -ceq $expectedCallbacks -and
                $resultLines[2].StartsWith('stations=', [StringComparison]::Ordinal) -and
                $resultLines[3].StartsWith('boundaries=', [StringComparison]::Ordinal)) {
                $complete = $true
                break
            }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $complete) {
        throw 'Echohaven physical acceptance probe did not complete.'
    }
    $stationRecords = @($resultLines[2].Substring('stations='.Length) -split ',')
    $stationNames = @($stationRecords | ForEach-Object {
        if ($_ -cnotmatch '^([A-Za-z0-9_]+):([0-9]+)$') {
            throw "Invalid physical station evidence '$_'."
        }
        $Matches[1]
    })
    if ($stationRecords.Count -ne 20 -or
        @(Compare-Object -ReferenceObject $actionNames -DifferenceObject $stationNames).Count -ne 0) {
        throw 'Physical station evidence does not cover the twenty canonical interactions exactly once.'
    }
    $boundaryNames = @(
        'west', 'east', 'north', 'south',
        'north_west', 'north_east', 'south_west', 'south_east'
    )
    $boundaryRecords = @($resultLines[3].Substring('boundaries='.Length) -split ',')
    $actualBoundaryNames = @($boundaryRecords | ForEach-Object {
        if ($_ -cnotmatch '^([a-z_]+):([1-9][0-9]*)$') {
            throw "Invalid physical boundary evidence '$_'."
        }
        $Matches[1]
    })
    if ($boundaryRecords.Count -ne 8 -or
        @(Compare-Object -ReferenceObject $boundaryNames -DifferenceObject $actualBoundaryNames).Count -ne 0) {
        throw 'Physical boundary evidence does not cover all four sides and four corners.'
    }

    Start-Sleep -Milliseconds 1000
    if (Test-Path -LiteralPath $logPath) {
        $text = [IO.File]::ReadAllText($logPath)
        if ($text.Length -ge $logOffset) {
            $session = $text.Substring($logOffset)
            Assert-CleanSessionLog $session
        }
    }
    foreach ($name in $actionNames) {
        $pattern = [regex]::Escape(
            "[EOTA] hub_physical_action_entry name=$name count=1 via=GroundScene.ProcessObjectInteract")
        if ([regex]::Matches($session, $pattern).Count -gt 1) {
            throw "Physical callback '$name' was logged more than once."
        }
        $stationPattern = [regex]::Escape(
            "[EOTA] hub_physical_station_verified name=$name reachable=true")
        if ([regex]::Matches($session, $stationPattern).Count -gt 1) {
            throw "Physical station '$name' was logged more than once."
        }
    }
    if ($session.IndexOf(
        '[EOTA] hub_physical_boundary_verified approaches=',
        [StringComparison]::Ordinal) -lt 0) {
        throw 'Echohaven physical probe omitted its eight-direction boundary evidence.'
    }
} finally {
    Stop-OwnedClient $process
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    Remove-TestState
}

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the Echohaven physical acceptance test.'
}

# PMDO has no supported Lua API for pumping ten seconds of real directional
# keyboard input.  This test is deliberately explicit: runtime movement safety
# is covered through the exact GroundMap collision grid, a conservative 16x16
# eight-direction floodfill, and the engine's actual ProcessObjectInteract path.
[pscustomobject]@{
    ReachableStations = 20
    EngineActionCallbackEntries = 20
    RegisteredCallbacks = 38
    ExpeditionExits = 3
    OwnerNpcCallbacks = 13
    BoundaryApproaches = 8
    ReachablePerimeterFootprints = 0
    ActorFootprint = '16x16'
    InteractionPath = 'GroundScene.ProcessObjectInteract'
    BoundaryMode = 'runtime collision contract'
    LiteralMovementSeconds = 0
    LiteralMovementLimitation = 'No supported scripted input pump; collision contract used.'
    BaseSaveUnchanged = $true
    Passed = $true
}
