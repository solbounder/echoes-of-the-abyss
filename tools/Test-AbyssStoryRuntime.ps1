[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\artifacts\runtime-0.8.2-full',
    [string]$QuestRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss'),
    [int]$TimeoutSeconds = 180
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$executable = Join-Path $runtime 'PMDC.exe'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)
if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Dungeon 4 Abyss story test.'
}
& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -Source $QuestRoot `
    -RuntimeRoot $runtime | Out-Null

$token = [Guid]::NewGuid().ToString('N')
$storyResult = Join-Path $runtime "LOG\eota-abyss-story-$token.result"
$logOffset = if (Test-Path -LiteralPath $logPath) {
    [IO.File]::ReadAllText($logPath).Length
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
$info.EnvironmentVariables['EOTA_ABYSS_STORY_RUNTIME_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_ABYSS_STORY_RUNTIME_RESULT'] = $storyResult

$process = [Diagnostics.Process]::Start($info)
try {
    $expected = '[EOTA] abyss_story_runtime_probe chapter=outline_o4' +
        ' map=eota_echohaven watched=true boxes=10 cleanup=true'
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $complete = $false
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $logPath) {
            $log = [IO.File]::ReadAllText($logPath)
            if ($log.Length -ge $logOffset) {
                $session = $log.Substring($logOffset)
                foreach ($failure in @('Exception Depth:', 'LuaScriptException',
                    'missing localized dialogue resource')) {
                    if ($session.IndexOf($failure,
                            [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                        throw "Dungeon 4 Abyss story logged '$failure'."
                    }
                }
            }
        }
        if ((Test-Path -LiteralPath $storyResult) -and
            [IO.File]::ReadAllText($storyResult) -ceq $expected) {
            $complete = $true
            break
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $complete) {
        throw 'Dungeon 4 town story did not render and clean up in the engine.'
    }
} finally {
    $process.Refresh()
    if (-not $process.HasExited) {
        Stop-Process -Id $process.Id -Force
        $process.WaitForExit()
    }
    Remove-Item -LiteralPath $storyResult -Force `
        -ErrorAction SilentlyContinue
}

[pscustomobject]@{
    Chapter = 'outline_o4'
    Map = 'eota_echohaven'
    Watched = $true
    DialogueBoxes = 10
    Cleanup = $true
    Passed = $true
}
