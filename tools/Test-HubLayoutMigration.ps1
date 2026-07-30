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
$questBackup = "$questSave.bak"
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Echohaven layout-migration test.'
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

function Invoke-LayoutClient(
    [ValidateSet('seed', 'migrate', 'verify')]
    [string]$Mode,
    [string]$Expected,
    [switch]$Resume
) {
    $token = [Guid]::NewGuid().ToString('N')
    $resultPath = Join-Path $runtime "LOG\eota-hub-layout-$token.result"
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $executable
    $info.Arguments = '-dev -lang en -quest Echoes_of_the_Abyss'
    $info.WorkingDirectory = $runtime
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
    $info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
    $info.EnvironmentVariables['EOTA_HUB_LAYOUT_PROBE'] = $Mode
    $info.EnvironmentVariables['EOTA_HUB_LAYOUT_PROBE_RESULT'] = $resultPath
    $info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
    foreach ($name in @(
        'EOTA_AUTORUN_HERO', 'EOTA_AUTORUN_OUTCOME', 'EOTA_AUTORUN_RESUME',
        'EOTA_INTRO_PROBE', 'EOTA_TEAM_HOUSE_PROBE', 'EOTA_ECONOMY_PROBE',
        'EOTA_TOWN_PROBE', 'EOTA_HUB_VISUAL_REVIEW', 'EOTA_HUB_VISUAL_TIER')) {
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
        while ([DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 500
            if (Test-Path -LiteralPath $resultPath) {
                try { $value = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { $value = '' }
                if ($value -ceq $Expected) { return }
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
                        throw "Echohaven layout '$Mode' client encountered an exception."
                    }
                }
            }
            $process.Refresh()
            if ($process.HasExited) { break }
        }
        throw "Echohaven layout '$Mode' client did not complete."
    } finally {
        Stop-OwnedClient $process
        Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
Remove-TestState
Invoke-LayoutClient -Mode seed -Expected 'mode=seed sentinel=false saved=true'
if (-not (Test-Path -LiteralPath $questSave)) {
    throw 'Hub layout seed did not create a Quest main save.'
}
$legacyHash = Get-OptionalHash $questSave

Invoke-LayoutClient -Mode migrate -Resume -Expected 'mode=migrate sentinel=true saved=true'
if (-not (Test-Path -LiteralPath $questBackup) -or
    (Get-OptionalHash $questBackup) -cne $legacyHash) {
    throw 'Hub layout migration did not preserve the exact legacy save backup.'
}
$migratedHash = Get-OptionalHash $questSave
$backupHash = Get-OptionalHash $questBackup
if ($migratedHash -ceq $legacyHash) {
    throw 'Hub layout migration did not serialize the current map.'
}

Invoke-LayoutClient -Mode verify -Resume -Expected 'mode=verify sentinel=true saved=false'
if ((Get-OptionalHash $questSave) -cne $migratedHash -or
    (Get-OptionalHash $questBackup) -cne $backupHash) {
    throw 'Clean hub layout restart rewrote the save or its backup.'
}
if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the hub layout migration test.'
}

[pscustomobject]@{
    LegacySentinel = $false
    BackupMatchesLegacySave = $true
    ReloadedAsset = 'eota_echohaven'
    CurrentSentinel = $true
    ThirdRestartReadOnly = $true
    BaseSaveUnchanged = $true
    SchemaVersion = 11
    Passed = $true
}
