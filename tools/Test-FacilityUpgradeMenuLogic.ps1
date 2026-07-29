[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repoRoot 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$harness = Join-Path $repoRoot 'tests\facility_upgrade_menu_harness.lua'
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script'
$output = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $scriptRoot $harness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Facility upgrade menu harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } |
    Select-Object -Last 1
if ($null -eq $line) { throw 'Facility upgrade menu harness omitted its result.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'facility-upgrade-menu' -or $result.passed -ne $true -or
    $result.cases -ne 19) {
    throw 'Facility upgrade menu harness returned an invalid result.'
}
[pscustomobject]@{ Facilities=14; Cases=$result.cases; Passed=$true }
