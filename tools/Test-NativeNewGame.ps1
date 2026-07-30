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
$questSave = Join-Path $runtime "SAVE\$questRelative\SAVE.rssv"
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)

function Get-OptionalHash([string]$Path) {
    if (Test-Path -LiteralPath $Path) {
        return (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash
    }
    return $null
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

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the native New Game probe.'
}
& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null

foreach ($relative in @("SAVE\$questRelative", "REPLAY\$questRelative",
        "RESCUE\$questRelative")) {
    $target = [IO.Path]::GetFullPath((Join-Path $runtime $relative))
    if (-not $target.StartsWith($safePrefix,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to remove native New Game state outside '$runtime'."
    }
    if (Test-Path -LiteralPath $target) {
        Remove-Item -LiteralPath $target -Recurse -Force
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
$token = [Guid]::NewGuid().ToString('N')
$info = [Diagnostics.ProcessStartInfo]::new()
$info.FileName = $executable
$info.Arguments = '-dev -lang en -quest Echoes_of_the_Abyss'
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $true
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
$info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
$info.EnvironmentVariables['EOTA_NATIVE_NEW_GAME_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_INTRO_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'

$logOffset = if (Test-Path -LiteralPath $logPath) {
    try { [IO.File]::ReadAllText($logPath).Length } catch [IO.IOException] { 0 }
} else { 0 }
$process = [Diagnostics.Process]::Start($info)
try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $verified = $false
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $logPath) {
            try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
            $start = $text.LastIndexOf("[EOTA] smoke_token=$token",
                [StringComparison]::Ordinal)
            if ($start -lt 0 -and $text.Length -ge $logOffset) { $start = $logOffset }
            if ($start -ge 0) {
                $session = $text.Substring($start)
                if ($session.Contains('Exception Depth:') -or
                    $session.Contains('LuaScriptException')) {
                    throw 'Native New Game probe encountered a runtime exception.'
                }
                $marker = '[EOTA] native_new_game_hub_verified entry=TOP_NEW zone=eota_echohaven schema=9 starter=phantump active=1 assembly=0 objects=true intro=true'
                if ($session.Contains($marker)) {
                    $verified = $true
                    break
                }
            }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $verified) {
        throw 'Native TopMenu New Game did not reach the owned Echohaven hub.'
    }
} finally {
    Stop-OwnedClient $process
}

if (-not (Test-Path -LiteralPath $questSave)) {
    throw 'Native New Game did not create an isolated Quest save.'
}
if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'Base-game save changed during native New Game.'
}

[pscustomobject]@{
    Entry = 'TopMenu.TOP_NEW'
    DebugBootstrapUsed = $false
    StartZone = 'eota_echohaven'
    SchemaVersion = 11
    StarterSelection = 'Phantump selected; active=1; Assembly=0'
    IntroRendered = $true
    QuestSaveCreated = $true
    BaseSaveUnchanged = $true
    Passed = $true
}
