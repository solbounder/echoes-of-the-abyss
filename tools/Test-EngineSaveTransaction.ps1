[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$Dotnet = 'C:\src\pmd-eota\.dotnet\dotnet.exe',
    [switch]$SkipEngineBuild
)

$ErrorActionPreference = 'Stop'
$engineRoot = Join-Path $UpstreamRoot 'PMDC\RogueEssence'
$dataManager = Join-Path $engineRoot 'RogueEssence\Data\DataManager.cs'
$gameProgress = Join-Path $engineRoot 'RogueEssence\Data\GameProgress.cs'
$transaction = Join-Path $engineRoot 'RogueEssence\Data\SaveTransaction.cs'

foreach ($path in @($Dotnet, $dataManager, $gameProgress, $transaction)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Required path is missing: $path"
    }
}

$progressText = Get-Content -LiteralPath $gameProgress -Raw
$prepareAt = $progressText.IndexOf('PrepareMainGameState();')
$archiveAt = $progressText.IndexOf('EndPlay(this, StartDate);', $prepareAt)
$commitAt = $progressText.IndexOf('CommitPreparedMainGameState();', $archiveAt)
if ($prepareAt -lt 0 -or $archiveAt -le $prepareAt -or $commitAt -le $archiveAt) {
    throw 'Cleared-run transaction order is not Prepare -> EndPlay -> Commit.'
}

$managerText = Get-Content -LiteralPath $dataManager -Raw
foreach ($needle in @(
    'SAVE_BACKUP_FILE_PATH',
    'SAVE_PENDING_FILE_PATH',
    'RecoverPreparedMainGameState',
    'FileOptions.WriteThrough'
)) {
    $haystack = if ($needle -eq 'FileOptions.WriteThrough') {
        Get-Content -LiteralPath $transaction -Raw
    } else {
        $managerText
    }
    if (-not $haystack.Contains($needle)) {
        throw "Missing save-transaction contract: $needle"
    }
}

$env:DOTNET_CLI_HOME = 'C:\src\pmd-eota\.dotnet-home'
$env:NUGET_PACKAGES = 'C:\src\pmd-eota\.nuget\packages'
$project = Join-Path $PSScriptRoot '..\tests\Eota.SaveTransactionHarness\Eota.SaveTransactionHarness.csproj'
& $Dotnet run --project $project -c Release -p:EngineSourceRoot=$engineRoot
if ($LASTEXITCODE -ne 0) {
    throw "Crash-injection harness failed with exit code $LASTEXITCODE."
}

if (-not $SkipEngineBuild) {
    & $Dotnet build (Join-Path $engineRoot 'RogueEssence\RogueEssence.csproj') -c Release --no-restore
    if ($LASTEXITCODE -ne 0) {
        throw "RogueEssence build failed with exit code $LASTEXITCODE."
    }
}

Write-Host 'PASS: atomic main-save and cleared-adventure handoff'
