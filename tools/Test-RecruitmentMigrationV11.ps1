[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repoRoot 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$harness = Join-Path $repoRoot 'tests\recruitment_migration_v11_harness.lua'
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
    throw "Recruitment schema-v11 migration harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object {
    $_.ToString().StartsWith($prefix)
} | Select-Object -Last 1
if ($null -eq $line) {
    throw 'Recruitment schema-v11 migration harness omitted its result marker.'
}
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'recruitment-migration-v11' -or
    $result.schemaVersion -ne 11 -or $result.passed -ne $true -or
    $result.cases -lt 6) {
    throw 'Recruitment schema-v11 migration harness returned an invalid result.'
}
[pscustomobject]@{
    Schema = 11
    Cases = $result.cases
    Coverage = 'fresh, pending one/five shape, mid-reveal, idempotency, corrupt rejection'
    Passed = $true
}
