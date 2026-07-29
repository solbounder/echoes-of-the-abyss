[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$RuntimeExecutable,
    [string]$QuestRoot,
    [int]$TimeoutSeconds = 180,
    [switch]$Visible
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($QuestRoot)) {
    $QuestRoot = Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss'
}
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
    throw 'Close PMDC before running the mission and evolution runtime test.'
}
if (-not (Test-Path -LiteralPath $executable)) {
    throw "PMDC runtime not found at '$runtime'."
}
& (Join-Path $PSScriptRoot 'Test-EvolutionUiStatic.ps1') | Out-Null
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
$resultPath = Join-Path ([IO.Path]::GetTempPath()) (
    "eota-mission-evolution-$token.txt")
$logOffset = if (Test-Path -LiteralPath $logPath) {
    try { [IO.File]::ReadAllText($logPath).Length } catch [IO.IOException] { 0 }
} else { 0 }

function New-ProbeStartInfo([switch]$Resume) {
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $executable
    $info.Arguments = '-dev -lang en -quest Echoes_of_the_Abyss'
    $info.WorkingDirectory = $runtime
    $info.UseShellExecute = $false
    $info.CreateNoWindow = -not $Visible
    $info.WindowStyle = if ($Visible) {
        [Diagnostics.ProcessWindowStyle]::Normal
    } else {
        [Diagnostics.ProcessWindowStyle]::Hidden
    }
    $info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
    $info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_MISSION_EVOLUTION_RUNTIME_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_MISSION_EVOLUTION_RUNTIME_RESULT'] = $resultPath
    if ($Resume) {
        $info.EnvironmentVariables['EOTA_AUTORUN_RESUME'] = '1'
    } else {
        $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
    }
    return $info
}

function Invoke-ProbeClient([string]$Expected, [switch]$Resume) {
    $script:logOffset = if (Test-Path -LiteralPath $logPath) {
        try { [IO.File]::ReadAllText($logPath).Length } catch [IO.IOException] { 0 }
    } else { 0 }
    $process = [Diagnostics.Process]::Start((New-ProbeStartInfo -Resume:$Resume))
    try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $complete = $false
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $logPath) {
            try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
            if ($text.Length -ge $logOffset) {
                $session = $text.Substring($logOffset)
                foreach ($failure in @('Exception Depth:', 'LuaScriptException',
                    'Could not deserialize file', 'Missing Data: EOTA_Mission_Letter')) {
                    if ($session.IndexOf($failure, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                        throw "Mission and evolution runtime logged '$failure'."
                    }
                }
            }
        }
        if (Test-Path -LiteralPath $resultPath) {
            try { $result = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { continue }
            if ($result -ceq $Expected) {
                $complete = $true
                break
            }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $complete) {
        $phase = if ($Resume) { 'resume' } else { 'bootstrap' }
        throw "The engine did not complete the mission and evolution $phase phase."
    }
    } finally {
        Stop-OwnedClient $process
    }
}

$prepared = '[EOTA] mission_evolution_runtime_probe prepared=true'
$expected = '[EOTA] mission_evolution_runtime_probe' +
    ' mission_menu=true mission_modes=true callbacks=true' +
    ' menu_service=true settings=true' +
    ' evolution_menu=true letter=12x12 animation=true' +
    ' evolved=metapod price=2500 wallet=7500 transaction=true'
try {
    Invoke-ProbeClient -Expected $prepared
    Invoke-ProbeClient -Expected $expected -Resume
} finally {
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    Remove-TestState
}

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the mission and evolution runtime test.'
}

[pscustomobject]@{
    MissionBoardTwoPane = $true
    MissionBoardCallbacks = $true
    MissionActiveList = $true
    MissionMenuService = $true
    RewardSettingsPage = $true
    EvolutionMenuTwoPane = $true
    MissionLetter = '12x12'
    Evolution = 'caterpie->metapod'
    Price = 2500
    WalletAfter = 7500
    EvolutionTransaction = $true
    EvolutionAnimationRuntime = $true
    Passed = $true
}
