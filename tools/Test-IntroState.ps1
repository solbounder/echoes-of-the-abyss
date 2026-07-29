[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$scriptRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Script'
$harness = Join-Path $root 'tests\intro_state_harness.lua'
if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}
$output = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $scriptRoot $harness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Intro state harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } |
    Select-Object -Last 1
if ($null -eq $line) { throw 'Intro state harness omitted its result.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'intro-state-v2' -or $result.schemaVersion -ne 2 -or
    $result.cases -lt 8 -or -not $result.passed -or
    -not $result.legacyPreserved -or -not $result.futurePreserved) {
    throw 'Intro state harness returned an invalid result.'
}
[pscustomobject]@{
    Schema = $result.schemaVersion
    Cases = $result.cases
    LegacyPreserved = $result.legacyPreserved
    FuturePreserved = $result.futurePreserved
    Passed = $result.passed
}
