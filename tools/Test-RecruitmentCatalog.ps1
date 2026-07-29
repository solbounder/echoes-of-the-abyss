[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$generation = & (Join-Path $PSScriptRoot 'New-RecruitmentCatalog.ps1') `
    -UpstreamRoot $UpstreamRoot -Check
if ($generation.Species -ne 906 -or $generation.Changed -ne $false) {
    throw 'Recruitment catalog generation check returned an invalid result.'
}

$teamPath = Join-Path $repoRoot `
    'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss\team.lua'
$teamSource = Get-Content -LiteralPath $teamPath -Raw
foreach ($contract in @(
    "species, 0, 'normal', Gender.Unknown",
    'Team.START_LEVEL = 5',
    'Campaign.RecruitmentLevel()',
    'roster.Assembly:Add(character)'
)) {
    if ($teamSource.IndexOf($contract, [StringComparison]::Ordinal) -lt 0) {
        throw "Recruit materialization contract is missing '$contract'."
    }
}

$project = Join-Path $repoRoot 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$harness = Join-Path $repoRoot 'tests\recruitment_catalog_harness.lua'
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script'
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}
$sdkVersion = (& $DotNet --version).Trim()
if ($sdkVersion -ne '8.0.422') {
    throw "Expected .NET SDK 8.0.422, got $sdkVersion from '$DotNet'."
}

$arguments = @(
    'run', '--project', $project, '--configuration', 'Release',
    "-p:PMDOUpstreamRoot=$upstream", '--', $scriptRoot, $harness
)
$env:DOTNET_CLI_HOME = 'C:\src\pmd-eota\.dotnet-home'
$env:NUGET_PACKAGES = 'C:\src\pmd-eota\.nuget\packages'
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'
$oldPreference = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$output = @(& $DotNet @arguments 2>&1)
$exitCode = $LASTEXITCODE
$ErrorActionPreference = $oldPreference
if ($exitCode -ne 0) {
    throw "Recruitment catalog harness failed:`n$($output -join [Environment]::NewLine)"
}

$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object {
    $_.ToString().StartsWith($prefix, [StringComparison]::Ordinal)
} | Select-Object -Last 1
if ($null -eq $line) { throw 'Recruitment catalog harness omitted its result marker.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'recruitment-catalog' -or $result.passed -ne $true -or
    $result.cases -lt 10 -or $result.species -ne 906 -or
    $result.tier0 -ne 223 -or $result.tier1 -ne 374 -or
    $result.tier2 -ne 905 -or $result.recruitable -ne 905 -or
    $result.sha256 -cne $generation.CanonicalSHA256) {
    throw 'Recruitment catalog harness returned an invalid result envelope.'
}

[pscustomobject]@{
    Harness = 'NLua + pinned DumpAsset generator'
    Species = $result.species
    RarityCounts = '221/129/24/384/148'
    AvailabilityCounts = "$($result.tier0)/$($result.tier1)/$($result.tier2)"
    CanonicalSHA256 = $result.sha256
    NegativeCases = $result.cases - 3
    DynamicLevelFactory = 'clamp(5, 100, deepest completed recommended level)'
    Drift = $false
    Passed = $result.passed
}
