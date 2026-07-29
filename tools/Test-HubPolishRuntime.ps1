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
    throw 'Close PMDC before running the Echohaven hub-polish runtime test.'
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
        if (-not $target.StartsWith($safePrefix,
            [StringComparison]::OrdinalIgnoreCase)) {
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
    foreach ($client in @(Get-Process PMDC -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -and $_.Path -ieq $executable })) {
        Stop-Process -Id $client.Id -Force
        $client.WaitForExit()
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
Remove-TestState
$token = [Guid]::NewGuid().ToString('N')
$resultPath = Join-Path ([IO.Path]::GetTempPath()) ("eota-hub-polish-$token.txt")
$logOffset = if (Test-Path -LiteralPath $logPath) {
    try { [IO.File]::ReadAllText($logPath).Length } catch [IO.IOException] { 0 }
} else { 0 }
$expected = "[EOTA] hub_polish_probe_result token=$token " +
    'team_house=true team_board=true post_office=true pelippers=2 ' +
    'facility_entries=14 selection_pages=2 visible_rows=7 ' +
    'detail_pages=2 summary_windows=2 portrait=timburr ambient_actions=12 ' +
    'sentret_choices=3 save_mutations=0'

$info = New-Object Diagnostics.ProcessStartInfo
$info.FileName = $executable
$info.Arguments = '-dev -lang de -quest Echoes_of_the_Abyss'
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $true
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
foreach ($name in @(
    'EOTA_HUB_LAYOUT_PROBE', 'EOTA_HUB_STABILITY_PROBE',
    'EOTA_HUB_PHYSICAL_PROBE', 'EOTA_HUB_VISUAL_REVIEW',
    'EOTA_HUB_POLISH_PROBE', 'EOTA_HUB_POLISH_PROBE_RESULT')) {
    $info.EnvironmentVariables.Remove($name)
}
$info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
$info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
$info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_HUB_POLISH_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_HUB_POLISH_PROBE_RESULT'] = $resultPath

$process = [Diagnostics.Process]::Start($info)
try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $complete = $false
    $session = ''
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $logPath) {
            try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
            if ($text.Length -ge $logOffset) {
                $session = $text.Substring($logOffset)
                foreach ($failure in @('Exception Depth:', 'LuaScriptException',
                    'stack traceback:')) {
                    if ($session.IndexOf($failure,
                        [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                        throw "Hub-polish runtime probe logged '$failure'."
                    }
                }
            }
        }
        if (Test-Path -LiteralPath $resultPath) {
            try { $result = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { continue }
            $complete = $result -ceq $expected
            if ($complete) { break }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $complete) {
        throw 'Echohaven hub-polish runtime probe did not complete.'
    }
} finally {
    Stop-OwnedClient $process
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    Remove-TestState
}

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the hub-polish runtime probe.'
}

[pscustomobject]@{
    TeamHouse = $true
    TeamBoard = $true
    PelipperStation = $true
    Pelippers = 2
    FacilityEntries = 14
    SelectionPages = 2
    VisibleRows = 7
    DetailPages = 2
    SummaryWindows = 2
    Portrait = 'timburr'
    AmbientActions = 12
    SentretChoices = 3
    BaseSaveUnchanged = $true
    Passed = $true
}
