[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 180,
    [ValidateSet('All', 'Texts', 'Boss')]
    [string]$Scope = 'All'
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$safePrefix = $runtime.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
$executable = Join-Path $runtime 'PMDC.exe'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)
$questRelative = 'MODS\Echoes_of_the_Abyss'
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the story engine runtime probe.'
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
            throw "Refusing to remove story test state outside '$runtime'."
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

function Invoke-StoryClient(
    [ValidateSet('en', 'de')][string]$Language,
    [ValidateSet('texts', 'boss')][string]$Mode,
    [string]$ExpectedMarker
) {
    $token = [Guid]::NewGuid().ToString('N')
    $resultPath = Join-Path $runtime "LOG\eota-story-engine-$token.result"
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $executable
    $info.Arguments = "-dev -lang $Language -quest Echoes_of_the_Abyss"
    $info.WorkingDirectory = $runtime
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
    $info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
    $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
    foreach ($name in @('EOTA_INTRO_PROBE', 'EOTA_CAMPAIGN_RUNTIME_PROBE',
        'EOTA_STORY_ENGINE_PROBE', 'EOTA_STORY_ENGINE_RESULT',
        'EOTA_STORY_BOSS_ENGINE_PROBE', 'EOTA_STORY_BOSS_ENGINE_RESULT')) {
        $info.EnvironmentVariables.Remove($name)
    }
    if ($Mode -eq 'texts') {
        $info.EnvironmentVariables['EOTA_STORY_ENGINE_PROBE'] = '1'
        $info.EnvironmentVariables['EOTA_STORY_ENGINE_RESULT'] = $resultPath
    } else {
        $info.EnvironmentVariables['EOTA_STORY_BOSS_ENGINE_PROBE'] = '1'
        $info.EnvironmentVariables['EOTA_STORY_BOSS_ENGINE_RESULT'] = $resultPath
        $info.EnvironmentVariables['EOTA_CAMPAIGN_RUNTIME_PROBE'] = 'story_boss'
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
                try { $result = [IO.File]::ReadAllText($resultPath) }
                catch [IO.IOException] { continue }
                if ($result.IndexOf($ExpectedMarker, [StringComparison]::Ordinal) -ge 0) {
                    return $result
                }
            }
            if (Test-Path -LiteralPath $logPath) {
                try { $text = [IO.File]::ReadAllText($logPath) }
                catch [IO.IOException] { continue }
                $start = $text.LastIndexOf("[EOTA] smoke_token=$token",
                    [StringComparison]::Ordinal)
                if ($start -lt 0 -and $text.Length -ge $logOffset) { $start = $logOffset }
                if ($start -ge 0) {
                    $session = $text.Substring($start)
                    if ($session.IndexOf('Exception Depth:', [StringComparison]::Ordinal) -ge 0 -or
                        $session.IndexOf('LuaScriptException', [StringComparison]::Ordinal) -ge 0 -or
                        $session.IndexOf('[SE]:[string "', [StringComparison]::Ordinal) -ge 0 -or
                        $session -match '\[SE\]:.*\.lua:\d+:') {
                        throw "Story engine '$Mode/$Language' client encountered an exception."
                    }
                }
            }
            $process.Refresh()
            if ($process.HasExited) { break }
        }
        throw "Story engine '$Mode/$Language' client did not reach its marker."
    } finally {
        Stop-OwnedClient $process
        Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
try {
    if ($Scope -ne 'Boss') {
        Remove-TestState
        $en = Invoke-StoryClient -Language en -Mode texts -ExpectedMarker `
            '[EOTA] story_engine_runtime_verified lang=en quest=213 echohaven=68 pelipper=8 boxes=289 actual=true'
        Remove-TestState
        $de = Invoke-StoryClient -Language de -Mode texts -ExpectedMarker `
            '[EOTA] story_engine_runtime_verified lang=de quest=213 echohaven=68 pelipper=8 boxes=289 actual=true'
    }
    if ($Scope -ne 'Texts') {
        Remove-TestState
        $boss = Invoke-StoryClient -Language en -Mode boss -ExpectedMarker `
            '[EOTA] story_boss_engine_verified map=boss_dragon_1 target=eota_guildmaster_trail fresh=true priority=0 rendered=3 seen=false actual=true'
    }
} finally {
    Remove-TestState
}

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the story engine runtime probe.'
}

$textEnabled = $Scope -ne 'Boss'
$bossEnabled = $Scope -ne 'Texts'
$textLanguages = if ($textEnabled) { 'de,en' } else { 'none' }
$questCount = if ($textEnabled) { 213 } else { 0 }
$echohavenCount = if ($textEnabled) { 68 } else { 0 }
$pelipperCount = if ($textEnabled) { 8 } else { 0 }
$textBoxes = if ($textEnabled) { 578 } else { 0 }
$bossBoxes = if ($bossEnabled) { 3 } else { 0 }

[pscustomobject]@{
    TextLanguages = $textLanguages
    QuestGlobalPerLanguage = $questCount
    EchohavenPhasePerLanguage = $echohavenCount
    PelipperPhasePerLanguage = $pelipperCount
    TextDialogueBoxesActuallyRendered = $textBoxes
    S5FreshMapHook = $bossEnabled
    S5PreludeBoxes = $bossBoxes
    TotalDialogueBoxesActuallyRendered = $textBoxes + $bossBoxes
    BaseSaveUnchanged = $true
    Passed = $true
}
