[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$scriptRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Script'
$harness = Join-Path $root 'tests\experience_harness.lua'
if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}
$output = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $scriptRoot $harness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Experience logic harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } |
    Select-Object -Last 1
if ($null -eq $line) { throw 'Experience logic harness omitted its result.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'experience-v1' -or $result.schemaVersion -ne 1 -or
    -not $result.passed -or $result.cases -ne 8) {
    throw 'Experience logic harness did not pass all cases.'
}

$experience = Get-Content -LiteralPath (Join-Path $scriptRoot `
    'echoes_of_the_abyss\experience.lua') -Raw
$service = Get-Content -LiteralPath (Join-Path $scriptRoot `
    'echoes_of_the_abyss\services\run_service\init.lua') -Raw
$events = Get-Content -LiteralPath (Join-Path $scriptRoot `
    'echoes_of_the_abyss\mission_events.lua') -Raw
if ($experience -notmatch 'events:Add\(BEFORE_PRIORITY,[\s\S]*EotaCombatExpBefore' -or
    $experience -notmatch 'events:Add\(AFTER_PRIORITY,[\s\S]*EotaCombatExpAfter' -or
    $experience -notmatch 'remove_scripts\(events, BEFORE_PRIORITY' -or
    $experience -notmatch 'remove_scripts\(events, AFTER_PRIORITY') {
    throw 'Central combat-EXP events no longer bracket native priority 10 idempotently.'
}
if ($service -notmatch 'Boss\.PrepareMap\(args\[0\], args\[1\]\)[\s\S]*Experience\.Attach\(args\[1\]\)[\s\S]*Defeats\.Attach\(args\[1\]\)') {
    throw 'Dungeon map initialization no longer attaches EXP after boss preparation.'
}
if ($events -match 'exp_effect\.OnDeaths' -or
    $events -match "SingleCharScriptEvent\('EotaLevelCapBefore'\)") {
    throw 'Generator-owned level-cap events were reintroduced.'
}
foreach ($handler in @('EotaLevelCapBefore', 'EotaLevelCapAfter',
        'EotaCombatExpBefore', 'EotaCombatExpAfter')) {
    if ($events -notmatch "function SINGLE_CHAR_SCRIPT\.$handler\(") {
        throw "Single-character EXP handler is in the wrong engine namespace: $handler"
    }
}
[pscustomobject]@{
    Schema = 1
    Cases = $result.cases
    NativePriority = 10
    ResumeSafe = $true
    BossSafe = $true
    Passed = $true
}
