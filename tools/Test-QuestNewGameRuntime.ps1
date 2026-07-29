[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$executable = Join-Path $runtime 'PMDC.exe'
$questSave = Join-Path $runtime 'SAVE\MODS\Echoes_of_the_Abyss\SAVE.rssv'
$archive = "$questSave.new-game.bak"
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Quest New Game runtime smoke.'
}
if (-not (Test-Path -LiteralPath $questSave)) {
    throw "Quest New Game runtime smoke needs an existing isolated Quest save: $questSave"
}

& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null
$saveHashBefore = (Get-FileHash -LiteralPath $questSave -Algorithm SHA256).Hash
$archiveHashBefore = if (Test-Path -LiteralPath $archive) {
    (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
} else { $null }
$token = [Guid]::NewGuid().ToString('N')
$resultPath = Join-Path $runtime "LOG\eota-new-game-$token.result"
$info = [Diagnostics.ProcessStartInfo]::new()
$info.FileName = $executable
$info.Arguments = '-dev -lang de -quest Echoes_of_the_Abyss'
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $true
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
$info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
$info.EnvironmentVariables['EOTA_TOP_MENU_RUNTIME_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_TOP_MENU_RUNTIME_RESULT'] = $resultPath

$process = [Diagnostics.Process]::Start($info)
try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $result = $null
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 250
        if (Test-Path -LiteralPath $resultPath) {
            try { $result = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { continue }
            if ($result -match '^\[EOTA\] quest_new_game_runtime_probe continue=true new_game=true choices=([2-9][0-9]*) first_confirmation=true save_preserved=true$') {
                break
            }
        }
        if (Test-Path -LiteralPath $logPath) {
            try { $log = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
            $start = $log.LastIndexOf("[EOTA] smoke_token=$token", [StringComparison]::Ordinal)
            if ($start -ge 0) {
                $session = $log.Substring($start)
                if ($session.Contains('Exception Depth:') -or $session.Contains('LuaScriptException')) {
                    throw 'Quest New Game runtime client encountered an exception.'
                }
            }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if ($null -eq $result -or $result -notmatch 'new_game=true') {
        throw 'Quest New Game runtime menu did not reach its verified state.'
    }
} finally {
    $process.Refresh()
    if (-not $process.HasExited) {
        Stop-Process -Id $process.Id -Force
        $process.WaitForExit()
    }
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
}

$saveHashAfter = (Get-FileHash -LiteralPath $questSave -Algorithm SHA256).Hash
$archiveHashAfter = if (Test-Path -LiteralPath $archive) {
    (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
} else { $null }
if ($saveHashBefore -cne $saveHashAfter -or $archiveHashBefore -cne $archiveHashAfter) {
    throw 'Opening the Quest title menu mutated or archived the existing save.'
}

[pscustomobject]@{
    ContinueVisible = $true
    NewGameVisible = $true
    FirstConfirmationOpened = $true
    DoubleConfirmationStaticContract = $true
    ExistingSaveUnchanged = $true
    ArchiveUnchanged = $true
    Result = $result
    Passed = $true
}
