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
$result = Join-Path $env:TEMP ('eota-resonance-chamber-{0}.txt' -f [Guid]::NewGuid())

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the Resonance Chamber preview.'
}
foreach ($required in @($executable, $save)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required Chamber preview path is missing: $required"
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
$info.EnvironmentVariables['EOTA_RESONANCE_CHAMBER_PREVIEW'] = '1'
$info.EnvironmentVariables['EOTA_RESONANCE_CHAMBER_PREVIEW_RESULT'] = $result
$process = [Diagnostics.Process]::Start($info)

try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while ([DateTime]::UtcNow -lt $deadline -and
        -not (Test-Path -LiteralPath $result)) {
        if ($process.HasExited) {
            throw "PMDC exited before the Chamber preview started (exit $($process.ExitCode))."
        }
        Start-Sleep -Milliseconds 250
    }
    if (-not (Test-Path -LiteralPath $result)) {
        throw "Resonance Chamber preview timed out after $TimeoutSeconds seconds."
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

foreach ($failure in @('LuaScriptException', 'Exception Depth:')) {
    if ($sessionLog.IndexOf($failure, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
        throw "Resonance Chamber runtime log contains '$failure'."
    }
}
if ($marker -cnotmatch
    '^\[EOTA\] resonance_chamber_preview tiers=6 reduced=false save_mutated=false$') {
    throw "Unexpected Chamber preview marker: $marker"
}
$saveAfter = (Get-FileHash -LiteralPath $save -Algorithm SHA256).Hash
if ($saveAfter -cne $saveBefore) {
    throw 'The process-local Resonance Chamber preview changed the Quest save.'
}

[pscustomobject]@{
    Passed = $true
    Runtime = $runtime
    Tiers = 6
    SaveMutated = $false
    Marker = $marker
}
