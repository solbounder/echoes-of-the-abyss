[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repoRoot 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$harness = Join-Path $repoRoot 'tests\attempt_construction_harness.lua'
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script'
if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}
$output = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $scriptRoot $harness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Attempt/construction harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } |
    Select-Object -Last 1
if ($null -eq $line) { throw 'Attempt/construction harness omitted its result.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'attempt-construction-v8' -or
    $result.schemaVersion -ne 10 -or $result.passed -ne $true -or
    $result.cases -lt 15) {
    throw 'Attempt/construction harness returned an invalid result.'
}
[pscustomobject]@{ Schema=10; Cases=$result.cases; Passed=$true }
