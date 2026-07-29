[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$scriptRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Script'
$harness = Join-Path $root 'tests\story_harness.lua'
if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}
$output = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $scriptRoot $harness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Story logic harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } |
    Select-Object -Last 1
if ($null -eq $line) { throw 'Story logic harness omitted its result.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'story-core-v1' -or $result.schemaVersion -ne 1 -or
    -not $result.passed -or $result.cases -lt 8 -or
    $result.seenIds -ne 15 -or -not $result.registryInitiallyEmpty) {
    throw 'Story logic harness did not pass all core cases.'
}
[pscustomobject]@{ Schema=1; SeenIds=15; Cases=$result.cases; Passed=$true }
