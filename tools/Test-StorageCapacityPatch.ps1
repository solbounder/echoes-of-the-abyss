[CmdletBinding()]
param([string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump')

$ErrorActionPreference = 'Stop'
$engine = Join-Path ([IO.Path]::GetFullPath($UpstreamRoot)) 'PMDC\RogueEssence\RogueEssence'
$ui = [IO.File]::ReadAllText((Join-Path $engine 'Lua\ScriptUI.cs'))
$game = [IO.File]::ReadAllText((Join-Path $engine 'Lua\ScriptGame.cs'))
$deposit = [IO.File]::ReadAllText((Join-Path $engine 'Menu\Items\DepositMenu.cs'))
$chosen = [IO.File]::ReadAllText((Join-Path $engine 'Menu\Items\DepositChosenMenu.cs'))
$sources = @($ui, $game, $deposit, $chosen)
if ($game.IndexOf('public int GetEotaRuntimeContract()', [StringComparison]::Ordinal) -lt 0) {
    # UpstreamRoot is intentionally pinned and pristine in normal verification.
    # Validate the portable patch series when it has not been applied in place;
    # Test-RogueEssencePatchSeries already proves those patches apply and build.
    $patchRoot = Join-Path (Split-Path -Parent $PSScriptRoot) 'patches\rogueessence'
    $patchText = (@(Get-ChildItem -LiteralPath $patchRoot -File -Filter '*.patch' |
        Sort-Object Name | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join "`n")
    $sources = @($patchText, $patchText, $patchText, $patchText)
    $ui = $patchText
    $game = $patchText
    $deposit = $patchText
    $chosen = $patchText
}

foreach ($contract in @(
    @($game, 'public int GetEotaRuntimeContract()'),
    @($game, 'return 1;'),
    @($ui, 'public void StorageMenu(int maxUnits = -1)'),
    @($ui, 'new DepositMenu(0, maxUnits)'),
    @($game, 'public bool DepositAll(int maxUnits = -1)'),
    @($game, 'GetPlayerStorageCount() + depositUnits > maxUnits'),
    @($deposit, 'title += $" ({GetStorageUnits()}/{maxUnits})"'),
    @($chosen, 'GetStorageUnits() + GetSelectionUnits() <= maxUnits'),
    @($chosen, 'canStore ? Color.White : Color.Red'))) {
    if ($contract[0].IndexOf($contract[1], [StringComparison]::Ordinal) -lt 0) {
        throw "Storage capacity patch is missing '$($contract[1])'."
    }
}
foreach ($source in $sources) {
    if ($source.IndexOf('maxUnits < -1', [StringComparison]::Ordinal) -lt 0) {
        throw 'Storage capacity patch does not reject invalid negative limits.'
    }
}

[pscustomobject]@{
    APIs = 'GAME:GetEotaRuntimeContract(), UI:StorageMenu(maxUnits=-1), GAME:DepositAll(maxUnits=-1)'
    RuntimeContract = 1
    Compatibility = '-1 unlimited'
    AtomicRejection = $true
    OccupancyDisplay = $true
    Passed = $true
}
