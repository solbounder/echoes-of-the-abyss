[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 150
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$safePrefix = $runtime.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
$executable = Join-Path $runtime 'PMDC.exe'
$questRelative = 'MODS\Echoes_of_the_Abyss'
$questSave = Join-Path $runtime "SAVE\$questRelative\SAVE.rssv"
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Echohaven production hub test.'
}
& (Join-Path $PSScriptRoot 'Test-EchohavenHubStatic.ps1') | Out-Host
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

function Invoke-HubClient(
    [ValidateSet('begin', 'resume', 'verify')]
    [string]$Mode,
    [string]$Expected,
    [switch]$Resume
) {
    $token = [Guid]::NewGuid().ToString('N')
    $resultPath = Join-Path $runtime "LOG\eota-team-house-$token.result"
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $executable
    $info.Arguments = '-dev -lang en -quest Echoes_of_the_Abyss'
    $info.WorkingDirectory = $runtime
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
    $info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
    $info.EnvironmentVariables['EOTA_TEAM_HOUSE_PROBE'] = $Mode
    $info.EnvironmentVariables['EOTA_TEAM_HOUSE_RESULT'] = $resultPath
    $info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
    foreach ($name in @('EOTA_AUTORUN_HERO', 'EOTA_AUTORUN_OUTCOME',
        'EOTA_AUTORUN_RESUME', 'EOTA_INTRO_PROBE', 'EOTA_RECRUITMENT_SPIKE')) {
        $info.EnvironmentVariables.Remove($name)
    }
    if ($Resume) {
        $info.EnvironmentVariables['EOTA_AUTORUN_RESUME'] = '1'
    } else {
        $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
    }

    $logOffset = if (Test-Path -LiteralPath $logPath) {
        try { [IO.File]::ReadAllText($logPath).Length } catch [IO.IOException] { 0 }
    } else { 0 }
    $process = [Diagnostics.Process]::Start($info)
    try {
        $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
        $complete = $false
        while ([DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 500
            if (Test-Path -LiteralPath $resultPath) {
                try { $value = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { $value = '' }
                if ($value -ceq $Expected) { $complete = $true; break }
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
                        throw "Echohaven Team House '$Mode' client encountered an exception."
                    }
                }
            }
            $process.Refresh()
            if ($process.HasExited) { break }
        }
        if (-not $complete) { throw "Echohaven Team House '$Mode' did not complete." }
    } finally {
        Stop-OwnedClient $process
        Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
Remove-TestState
Invoke-HubClient -Mode begin -Expected `
    '[EOTA] team_house_probe_result mode=begin leader=numel active=3 assembly=0 avatar=numel saved=true'
Invoke-HubClient -Mode resume -Resume -Expected `
    '[EOTA] team_house_probe_result mode=resume leader=wimpod active=1 assembly=2 avatar=wimpod saved=true'
if (-not (Test-Path -LiteralPath $questSave) -or
    -not (Test-Path -LiteralPath "$questSave.bak")) {
    throw 'Team House selection did not persist a Quest save and verified backup.'
}
$saveHashBeforeVerify = (Get-FileHash -Algorithm SHA256 -LiteralPath $questSave).Hash
Invoke-HubClient -Mode verify -Resume -Expected `
    '[EOTA] team_house_probe_result mode=verify leader=wimpod active=1 assembly=2 avatar=wimpod saved=false'
if ((Get-FileHash -Algorithm SHA256 -LiteralPath $questSave).Hash -cne
    $saveHashBeforeVerify) {
    throw 'Read-only Team House verification rewrote the Quest save.'
}
if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the Echohaven production hub test.'
}

[pscustomobject]@{
    Hub = 'Echohaven 38x32 sanitized Base Town'
    NPCs = 'Xatu,Kecleon,Timburr,Duskull,Kangaskhan,Electivire,Chatot,Audino,Spinda'
    TeamTransitions = 'Phantump solo -> explicit Numel/Wimpod recruits -> Wimpod solo'
    ImmediateLeaderAvatar = $true
    AssemblySplit = '1 active / 2 waiting'
    RestartCount = 2
    FinalVerificationReadOnly = $true
    BackupVerified = $true
    BaseSaveUnchanged = $true
    EnginePatchRequired = $false
    Passed = $true
}
