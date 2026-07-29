[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateRange(1, 9999999)]
    [int]$Amount,
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 90
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$executable = Join-Path $runtime 'PMDC.exe'
$save = Join-Path $runtime 'SAVE\MODS\Echoes_of_the_Abyss\SAVE.rssv'
$result = Join-Path $env:TEMP ('eota-money-{0}.txt' -f [Guid]::NewGuid())

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before changing the Quest wallet.'
}
if (-not (Test-Path -LiteralPath $executable)) {
    throw "PMDC executable not found: $executable"
}
if (-not (Test-Path -LiteralPath $save)) {
    throw "Quest save not found: $save"
}

& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null

$info = [Diagnostics.ProcessStartInfo]::new()
$info.FileName = $executable
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.Arguments = '-dev -quest Echoes_of_the_Abyss'
$info.EnvironmentVariables['EOTA_DEV_GRANT_MONEY'] = [string]$Amount
$info.EnvironmentVariables['EOTA_DEV_GRANT_MONEY_RESULT'] = $result
$process = [Diagnostics.Process]::Start($info)

try {
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while ([DateTime]::UtcNow -lt $deadline -and
        -not (Test-Path -LiteralPath $result)) {
        if ($process.HasExited) {
            throw "PMDC exited before the money grant completed (exit $($process.ExitCode))."
        }
        Start-Sleep -Milliseconds 250
    }
    if (-not (Test-Path -LiteralPath $result)) {
        throw "Timed out waiting for the Quest money grant after $TimeoutSeconds seconds."
    }
    Get-Content -LiteralPath $result -Raw
}
finally {
    if (-not $process.HasExited) {
        $process.Kill()
        $process.WaitForExit()
    }
    Remove-Item -LiteralPath $result -Force -ErrorAction SilentlyContinue
}
