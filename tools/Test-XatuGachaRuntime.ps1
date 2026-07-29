[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [ValidateRange(30, 180)]
    [int]$TimeoutSeconds = 90
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$executable = Join-Path $runtime 'PMDC.exe'
$save = Join-Path $runtime 'SAVE\MODS\Echoes_of_the_Abyss\SAVE.rssv'
$log = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)
$result = Join-Path $env:TEMP ('eota-xatu-gacha-{0}.txt' -f [Guid]::NewGuid())

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Xatu gacha runtime preview.'
}
foreach ($required in @($executable, $save)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required Xatu preview path is missing: $required"
    }
}

& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null
$saveBefore = (Get-FileHash -LiteralPath $save -Algorithm SHA256).Hash
$logOffset = if (Test-Path -LiteralPath $log) {
    (Get-Item -LiteralPath $log).Length
} else { 0L }

$info = [Diagnostics.ProcessStartInfo]::new()
$info.FileName = $executable
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.Arguments = '-dev -lang de -quest Echoes_of_the_Abyss'
$info.EnvironmentVariables['EOTA_AUTORUN_RESUME'] = '1'
$info.EnvironmentVariables['EOTA_XATU_GACHA_PREVIEW'] = '1'
$info.EnvironmentVariables['EOTA_XATU_GACHA_PREVIEW_AUTOCLOSE'] = '1'
$info.EnvironmentVariables['EOTA_XATU_GACHA_PREVIEW_RESULT'] = $result
$process = [Diagnostics.Process]::Start($info)

try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while ([DateTime]::UtcNow -lt $deadline -and
        -not (Test-Path -LiteralPath $result)) {
        if ($process.HasExited) {
            throw "PMDC exited before the Xatu preview completed (exit $($process.ExitCode))."
        }
        Start-Sleep -Milliseconds 250
    }
    if (-not (Test-Path -LiteralPath $result)) {
        throw "Xatu gacha runtime preview timed out after $TimeoutSeconds seconds."
    }
    $marker = (Get-Content -Raw -LiteralPath $result).Trim()
}
finally {
    if (-not $process.HasExited) {
        $process.Kill()
        $process.WaitForExit()
    }
    Remove-Item -LiteralPath $result -Force -ErrorAction SilentlyContinue
}

$stream = [IO.File]::Open($log, [IO.FileMode]::Open, [IO.FileAccess]::Read,
    [IO.FileShare]::ReadWrite)
try {
    if ($stream.Length -ge $logOffset) { $stream.Position = $logOffset }
    $reader = [IO.StreamReader]::new($stream)
    try { $sessionLog = $reader.ReadToEnd() } finally { $reader.Dispose() }
} finally { $stream.Dispose() }

foreach ($failure in @(
    'ScriptUI.OpenXatuGacha unavailable',
    'LuaScriptException',
    'Exception Depth:',
    'Xatu gacha preview used the dialogue fallback')) {
    if ($sessionLog.IndexOf($failure, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
        throw "Xatu gacha runtime preview log contains '$failure'."
    }
}
if ($marker -cnotmatch
    '^\[EOTA\] xatu_gacha_preview intent=(ack|cancel|skip) cards=5 runtime_ui=true save_mutated=false$') {
    throw "Unexpected Xatu preview marker: $marker"
}
$saveAfter = (Get-FileHash -LiteralPath $save -Algorithm SHA256).Hash
if ($saveAfter -cne $saveBefore) {
    throw 'The presentation-only Xatu preview changed the copied Quest save.'
}

[pscustomobject]@{
    Passed = $true
    Runtime = $runtime
    Cards = 5
    RuntimeUI = $true
    SaveMutated = $false
    Marker = $marker
}
