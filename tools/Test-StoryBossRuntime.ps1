[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'tests\Eota.LogicHarness\Eota.LogicHarness.csproj'
$scriptRoot = Join-Path $root 'quest\Echoes_of_the_Abyss\Data\Script'
$harness = Join-Path $root 'tests\story_boss_harness.lua'
$output = @(& $DotNet run --project $project --configuration Release `
    "-p:PMDOUpstreamRoot=$UpstreamRoot" -- $scriptRoot $harness 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Story boss runtime harness failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] module_harness_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } |
    Select-Object -Last 1
if ($null -eq $line) { throw 'Story boss runtime harness omitted its result.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.kind -cne 'story-boss-runtime-v1' -or
    $result.schemaVersion -ne 1 -or -not $result.passed -or
    $result.cases -lt 10 -or $result.s3Boxes -ne 11 -or
    -not $result.abortLeavesOpen -or
    -not $result.endSegmentExactlyOnce -or
    -not $result.simultaneousKoSuppressed -or
    $result.s5HookOrder -cne '-15,-10,-5,0' -or
    -not $result.s5HookNoArenaMutation -or $result.s5Boxes -ne 12 -or
    -not $result.s5NoGroundSave -or $result.s5CrashWindows -ne 3) {
    throw 'Story boss runtime harness did not pass the two part S3 contract.'
}
[pscustomobject]@{
    Schema=1; Cases=$result.cases; S3Boxes=$result.s3Boxes
    EndSegmentExactlyOnce=$true; S5HookOrder=$result.s5HookOrder; Passed=$true
}
