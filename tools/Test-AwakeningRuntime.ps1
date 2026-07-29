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
    throw 'Close PMDC before running the Awakening runtime smoke.'
}
if (-not (Test-Path -LiteralPath $executable -PathType Leaf)) {
    throw "PMDC runtime not found at '$runtime'."
}

function Get-OptionalHash([string]$Path) {
    if (Test-Path -LiteralPath $Path) {
        return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    }
    return $null
}

function Remove-TestState {
    foreach ($relative in @("SAVE\$questRelative", "REPLAY\$questRelative",
        "RESCUE\$questRelative")) {
        $target = [IO.Path]::GetFullPath((Join-Path $runtime $relative))
        if (-not $target.StartsWith(
                $safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove Awakening test state outside '$runtime'."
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

& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null
$baseHashBefore = Get-OptionalHash $baseSave
$token = [Guid]::NewGuid().ToString('N')
$resultPath = Join-Path $runtime "LOG\eota-awakening-$token.result"
$expected = '[EOTA] awakening_runtime_probe' +
    ' drop=true pickup=true item_use=true mega_form=1 sprite_form=1' +
    ' carryover=true' +
    ' bad_status_cancel=true death_cancel=true'
$process = $null

try {
    Remove-TestState
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    $logOffset = if (Test-Path -LiteralPath $logPath) {
        try { [IO.File]::ReadAllText($logPath).Length }
        catch [IO.IOException] { 0 }
    } else { 0 }

    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $executable
    $info.Arguments = '-dev -lang de -quest Echoes_of_the_Abyss'
    $info.WorkingDirectory = $runtime
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
    $info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
    $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
    $info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_CAMPAIGN_RUNTIME_PROBE'] = 'awakening'
    $info.EnvironmentVariables['EOTA_CAMPAIGN_RUNTIME_RESULT'] = $resultPath
    $info.EnvironmentVariables['EOTA_AWAKENING_RUNTIME_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_AWAKENING_RUNTIME_RESULT'] = $resultPath

    $process = [Diagnostics.Process]::Start($info)
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $complete = $false
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $resultPath) {
            try { $result = [IO.File]::ReadAllText($resultPath) }
            catch [IO.IOException] { continue }
            if ($result -ceq $expected) {
                $complete = $true
                break
            }
        }
        if (Test-Path -LiteralPath $logPath) {
            try { $text = [IO.File]::ReadAllText($logPath) }
            catch [IO.IOException] { continue }
            $start = $text.LastIndexOf(
                "[EOTA] smoke_token=$token", [StringComparison]::Ordinal)
            if ($start -lt 0 -and $text.Length -ge $logOffset) {
                $start = $logOffset
            }
            if ($start -ge 0) {
                $session = $text.Substring($start)
                foreach ($failure in @(
                    'Exception Depth:', 'LuaScriptException',
                    'Could not deserialize file', 'Missing Data:')) {
                    if ($session.IndexOf(
                            $failure,
                            [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                        throw "Awakening runtime client logged '$failure'."
                    }
                }
            }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $complete) {
        throw 'The live Awakening lifecycle did not reach its verified state.'
    }
} finally {
    Stop-OwnedClient $process
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
    Remove-TestState
}

if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during the Awakening runtime smoke.'
}

[pscustomobject]@{
    FloorDrop = $true
    ItemPickup = $true
    ItemUse = $true
    MegaForm = 'charizard/1'
    VisibleSpriteForm = 'charizard/1'
    FloorCarryOver = $true
    BadStatusCancellation = $true
    DeathCancellation = $true
    BaseSaveUnchanged = $true
    Passed = $true
}
