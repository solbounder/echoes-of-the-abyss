[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$scriptRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Script'
$harness = Join-Path $root 'tests\story_dispatch_harness.lua'
$output = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $scriptRoot $harness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Story runtime harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } |
    Select-Object -Last 1
if ($null -eq $line) { throw 'Story runtime harness omitted its result.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'story-dispatch-runtime-v1' -or
    $result.schemaVersion -ne 1 -or -not $result.passed -or
    $result.cases -lt 17 -or $result.s1Boxes -ne 5 -or
    $result.o2s2Boxes -ne 0 -or
    -not $result.o10VisibilityRestored -or
    $result.o11AnswersConsequenceFree -ne 3 -or
    -not $result.o12S4Separated -or -not $result.s4ExpeditionFallback -or
    -not $result.s6SettlementGated -or -not $result.s6DuskullConditional -or
    -not $result.cleanupBeforeSave) {
    throw 'Story runtime harness did not pass all S1 lifecycle cases.'
}
$directionHarness = Join-Path $root 'tests\story_direction_harness.lua'
$directionOutput = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $scriptRoot $directionHarness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Story direction harness failed:`n$($directionOutput -join [Environment]::NewLine)"
}
$directionLine = $directionOutput |
    Where-Object { $_.ToString().StartsWith($prefix) } | Select-Object -Last 1
if ($null -eq $directionLine) { throw 'Story direction harness omitted its result.' }
$directionResult = $directionLine.ToString().Substring($prefix.Length) |
    ConvertFrom-Json
if ($directionResult.kind -cne 'story-direction-v1' -or
    $directionResult.schemaVersion -ne 1 -or -not $directionResult.passed -or
    -not $directionResult.staged -or -not $directionResult.restored -or
    $directionResult.animatedTurns -ne 2 -or $directionResult.moves -ne 1 -or
    $directionResult.cameraMoves -ne 2) {
    throw 'Story direction did not preserve staging and cleanup contracts.'
}
$dePath = Join-Path $root 'quest\Echoes_of_the_Abyss\Strings\strings.de.resx'
$enPath = Join-Path $root 'quest\Echoes_of_the_Abyss\Strings\strings.resx'
[xml]$de = Get-Content -Raw -LiteralPath $dePath
[xml]$en = Get-Content -Raw -LiteralPath $enPath
$deStory = @($de.root.data | Where-Object name -like 'EOTA_STORY_*')
$enStory = @($en.root.data | Where-Object name -like 'EOTA_STORY_*')
$arguments = [object[]]@('A','B','C','D','E','F','G','H','I','J')
$rendered = 0
foreach ($entry in @($deStory + $enStory)) {
    try {
        [void][string]::Format(
            [Globalization.CultureInfo]::InvariantCulture,
            [string]$entry.value, $arguments)
    } catch {
        throw "Story resource failed runtime formatting for $($entry.name): $($_.Exception.Message)"
    }
    $rendered++
}
if ($deStory.Count -ne $enStory.Count -or $rendered -ne 346) {
    throw 'Story harness did not format the complete DE/EN resource set.'
}
[pscustomobject]@{
    Schema=1; Cases=$result.cases; S1Boxes=5
    Languages='de,en'; FormattedStrings=$rendered
    DirectionRestored=$directionResult.restored; Passed=$true
}
