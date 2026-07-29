[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$RuntimeExecutable,
    [string]$QuestRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss'),
    [int]$TimeoutSeconds = 180
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$safePrefix = $runtime.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
$executable = if ($RuntimeExecutable) {
    [IO.Path]::GetFullPath($RuntimeExecutable)
} else {
    Join-Path $runtime 'PMDC.exe'
}
$questRelative = 'MODS\Echoes_of_the_Abyss'
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Abyss map runtime test.'
}
if (-not (Test-Path -LiteralPath $executable)) {
    throw "PMDC runtime not found at '$runtime'."
}
& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -Source $QuestRoot `
    -RuntimeRoot $runtime | Out-Null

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
}

$baseHashBefore = Get-OptionalHash $baseSave
Remove-TestState
$token = [Guid]::NewGuid().ToString('N')
$resultPath = Join-Path ([IO.Path]::GetTempPath()) ("eota-abyss-map-$token.txt")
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
$info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
$info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
$info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_ABYSS_MAP_RUNTIME_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_ABYSS_MAP_RETURN_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_ABYSS_MAP_RUNTIME_RESULT'] = $resultPath

$process = [Diagnostics.Process]::Start($info)
try {
    $expected = '[EOTA] abyss_map_return_runtime_probe' +
        ' route=eota_abyss_route map=eota_echohaven source=gate' +
        ' authored=true actions=20 tropical=5 music=Base Town.ogg zoom=normal'
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $session = ''
    $complete = $false
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $logPath) {
            try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
            if ($text.Length -ge $logOffset) {
                $session = $text.Substring($logOffset)
                foreach ($failure in @('Exception Depth:', 'LuaScriptException',
                    'Could not deserialize file', 'Missing Data: eota_abyss_route')) {
                    if ($session.IndexOf($failure, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                        throw "Abyss map runtime logged '$failure'."
                    }
                }
            }
        }
        if (Test-Path -LiteralPath $resultPath) {
            try { $result = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { continue }
            if ($result -ceq $expected) {
                $complete = $true
                break
            }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $complete) {
        throw 'The engine did not deserialize and enter eota_abyss_route.'
    }
} finally {
    Stop-OwnedClient $process
    if (Test-Path -LiteralPath $resultPath) {
        Remove-Item -LiteralPath $resultPath -Force
    }
}

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the Abyss map runtime test.'
}

[pscustomobject]@{
    Map = 'eota_abyss_route'
    Size = '42x72'
    ActiveChar = 'player'
    EntryMarkers = 2
    Zoom = 'x2Far'
    ReturnedMap = 'eota_echohaven'
    AuthoredHubRestored = $true
    TownMusicRestored = $true
    EngineDeserialized = $true
    Passed = $true
}
