[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$PatchRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'patches\rogueessence')
)

$ErrorActionPreference = 'Stop'
$source = Join-Path ([IO.Path]::GetFullPath($UpstreamRoot)) 'PMDC\RogueEssence'
$tempBase = Join-Path ([IO.Path]::GetTempPath()) 'pmd-eota-gameplay-input-patch-smoke'
$testRoot = Join-Path $tempBase ([Guid]::NewGuid().ToString('N'))
$safePrefix = [IO.Path]::GetFullPath($tempBase).TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
if (-not $testRoot.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Unsafe gameplay input patch test root '$testRoot'."
}

try {
    $manifest = [IO.File]::ReadAllText((Join-Path $PatchRoot 'series.json')) |
        ConvertFrom-Json
    $patches = @($manifest.Patches)
    if ($patches.Count -ne 16 -or
        [string]$patches[13].File -cne
            '0014-fix-consume-immobilized-movement-taps.patch' -or
        [string]$patches[13].Commit -cne
            '43aaee1f6aff816cc62374c2fa0b187aabcf94da' -or
        [string]$patches[14].File -cne
            '0015-feat-add-registered-throwable-shortcut.patch' -or
        [string]$patches[14].Commit -cne
            '31698d2bcce91a88062dfc29694a0a486475e36a' -or
        [string]$patches[15].File -cne
            '0016-fix-move-skill-preview-to-ZL-plus-R.patch' -or
        [string]$patches[15].Commit -cne
            'b7119150a5157d28a98b70f0e6e6b751b7067b9b') {
        throw 'The gameplay input patches are not locked at positions 14 through 16.'
    }

    $fakePmdc = Join-Path $testRoot 'PMDC'
    $clone = Join-Path $fakePmdc 'RogueEssence'
    [IO.Directory]::CreateDirectory($fakePmdc) | Out-Null
    & git -c core.longpaths=true clone --no-hardlinks --no-checkout $source $clone | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Unable to clone RogueEssence for gameplay input test.' }
    & git -c advice.detachedHead=false -C $clone checkout --quiet --detach $manifest.BaselineCommit
    if ($LASTEXITCODE -ne 0) { throw 'Unable to check out the RogueEssence baseline.' }
    & (Join-Path $PSScriptRoot 'Apply-RogueEssencePatches.ps1') `
        -UpstreamRoot $testRoot -PatchRoot $PatchRoot | Out-Null

    $engine = Join-Path $clone 'RogueEssence'
    $dungeon = [IO.File]::ReadAllText((Join-Path $engine 'Dungeon\DungeonScene.cs'))
    $team = [IO.File]::ReadAllText((Join-Path $engine 'Dungeon\Team.cs'))
    $itemMenu = [IO.File]::ReadAllText((Join-Path $engine 'Menu\Items\ItemChosenMenu.cs'))
    $hotkey = [IO.File]::ReadAllText((Join-Path $engine 'Menu\Notices\HotkeyMenu.cs'))

    foreach ($needle in @(
        'FocusedCharacter.CantWalk && input.Direction != Dir8.None && input.Direction != input.PrevDirection',
        'new GameAction(GameAction.ActionType.Wait, Dir8.None)',
        'input.JustPressed(FrameInput.InputType.SkillPreview)',
        'input[FrameInput.InputType.LeaderSwapForth]',
        'ActiveTeam.GetRegisteredItemSlot()',
        'new GameAction(GameAction.ActionType.Throw, Dir8.None, itemSlot)')) {
        if ($dungeon.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
            throw "Dungeon gameplay input contract is missing '$needle'."
        }
    }

    foreach ($needle in @(
        '[JsonConverter(typeof(ItemConverter))]',
        'public string RegisteredItem;',
        'RegisteredItem = "";',
        'public int GetRegisteredItemSlot()',
        'if (GetInv(ii).ID == RegisteredItem)')) {
        if ($team.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
            throw "Registered throwable save contract is missing '$needle'."
        }
    }

    foreach ($needle in @(
        'entry.UsageType == ItemData.UseType.Throw',
        '"MENU_FAVORITE_OFF" : "MENU_FAVORITE"',
        'team.RegisteredItem = team.RegisteredItem == item.ID ? "" : item.ID;')) {
        if ($itemMenu.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
            throw "Throwable registration menu is missing '$needle'."
        }
    }

    foreach ($needle in @(
        'team.GetRegisteredItemSlot()',
        'GetControlString(FrameInput.InputType.LeaderSwapForth)',
        'GetControlString(FrameInput.InputType.SkillPreview)',
        'controlText += " | " + itemControl + ": " + item.GetDisplayName()',
        'Text.FormatKey("MENU_SKILL_PREVIEW")')) {
        if ($hotkey.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
            throw "Registered throwable hotkey notice is missing '$needle'."
        }
    }

    [pscustomobject]@{
        ImmobilizedMovement = 'new directional press consumes one wait'
        HeldDirectionRepeats = $false
        RegisteredThrowable = 'bag favorite by item ID'
        QuickThrow = 'ZL plus newly pressed ZR'
        SkillPreview = 'ZL plus R with or without a registered item'
        LeaderSwap = 'R alone remains unchanged'
        Passed = $true
    }
} finally {
    if (Test-Path -LiteralPath $testRoot) {
        $resolved = [IO.Path]::GetFullPath($testRoot)
        if (-not $resolved.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove unexpected gameplay input test root '$resolved'."
        }
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
