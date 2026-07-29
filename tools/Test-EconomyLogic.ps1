[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repoRoot 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$harness = Join-Path $repoRoot 'tests\economy_harness.lua'
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script'
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}
$arguments = @('run', '--project', $project, '--configuration', 'Release',
    "-p:PMDOUpstreamRoot=$upstream", '--', $scriptRoot, $harness)
$env:DOTNET_CLI_HOME = 'C:\src\pmd-eota\.dotnet-home'
$env:NUGET_PACKAGES = 'C:\src\pmd-eota\.nuget\packages'
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'
$old = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$output = @(& $DotNet @arguments 2>&1)
$exitCode = $LASTEXITCODE
$ErrorActionPreference = $old
if ($exitCode -ne 0) {
    throw "Schema/economy harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } | Select-Object -Last 1
if ($null -eq $line) { throw 'Schema/economy harness omitted its result marker.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'economy-v8' -or $result.passed -ne $true -or
    $result.schemaVersion -ne 10 -or $result.cases -lt 11) {
    throw 'Schema/economy harness returned an invalid result envelope.'
}
[pscustomobject]@{
    Schema = 10
    Cases = $result.cases
    Coverage = 'v3/v4 migration, batch reveal, token curve, interest, pity, first-clear rewards'
    Passed = $true
}
