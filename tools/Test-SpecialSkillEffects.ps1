$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$harness = Join-Path $root 'tests\special_skill_effects_harness.lua'
$scriptRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Script'
$upstream = 'C:\src\pmd-eota\upstream\PMDODump'
$dotnet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
if (-not (Test-Path -LiteralPath $dotnet)) { $dotnet = (Get-Command dotnet -ErrorAction Stop).Source }
$output = @(& $dotnet run --project $project --configuration Release "-p:PMDOUpstreamRoot=$upstream" -- $scriptRoot $harness 2>&1)
if ($LASTEXITCODE -ne 0 -or -not ($output -match '"special-skill-effects-v1"')) {
  throw "Special skill effects harness failed:`n$($output -join [Environment]::NewLine)"
}
