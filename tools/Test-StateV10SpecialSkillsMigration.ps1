[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repo 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$harness = Join-Path $repo 'tests\state_v10_special_skills_harness.lua'
$questScript = Join-Path $repo 'quest\Echoes_of_the_Abyss\Data\Script'
if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}

$output = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $questScript $harness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Special Skill schema-v10 migration harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object {
    $_.ToString().StartsWith($prefix)
} | Select-Object -Last 1
if ($null -eq $line) {
    throw 'Special Skill schema-v10 migration harness omitted its result.'
}
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'special-skills-migration-v10' -or
    $result.schemaVersion -ne 10 -or $result.converted -ne 10 -or
    $result.cleared -ne 4 -or -not $result.retrySafe -or
    -not $result.passed) {
    throw 'Special Skill schema-v10 migration harness returned an invalid result.'
}
[pscustomobject]@{
    Schema = 10
    Converted = $result.converted
    Cleared = $result.cleared
    RetrySafe = $result.retrySafe
    Passed = $true
}
