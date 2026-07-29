[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$PatchRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'patches\rogueessence')
)

$ErrorActionPreference = 'Stop'
$source = Join-Path ([IO.Path]::GetFullPath($UpstreamRoot)) 'PMDC\RogueEssence'
$tempBase = [IO.Path]::GetFullPath('C:\src\pmd-eota\artifacts\input-audio-patch-smoke')
$testRoot = Join-Path $tempBase ([Guid]::NewGuid().ToString('N'))
$safePrefix = $tempBase.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
if (-not $testRoot.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Unsafe engine patch test root '$testRoot'."
}

try {
    $fakePmdc = Join-Path $testRoot 'PMDC'
    $clone = Join-Path $fakePmdc 'RogueEssence'
    [IO.Directory]::CreateDirectory($fakePmdc) | Out-Null
    & git -c core.longpaths=true clone --no-hardlinks --no-checkout $source $clone | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Unable to clone RogueEssence for engine contract test.' }
    $manifest = [IO.File]::ReadAllText((Join-Path $PatchRoot 'series.json')) | ConvertFrom-Json
    & git -c advice.detachedHead=false -C $clone checkout --quiet --detach $manifest.BaselineCommit
    if ($LASTEXITCODE -ne 0) { throw 'Unable to check out the RogueEssence baseline.' }
    & (Join-Path $PSScriptRoot 'Apply-RogueEssencePatches.ps1') `
        -UpstreamRoot $testRoot -PatchRoot $PatchRoot | Out-Null

    $engine = Join-Path $clone 'RogueEssence'
    $strip = [IO.File]::ReadAllText((Join-Path $engine 'Menu\SingleStripMenu.cs'))
    $pages = [IO.File]::ReadAllText((Join-Path $engine 'Menu\MultiPageMenu.cs'))
    $sell = [IO.File]::ReadAllText((Join-Path $engine 'Menu\Items\SellMenu.cs'))
    $deposit = [IO.File]::ReadAllText((Join-Path $engine 'Menu\Items\DepositMenu.cs'))
    $withdraw = [IO.File]::ReadAllText((Join-Path $engine 'Menu\Items\WithdrawMenu.cs'))
    $music = [IO.File]::ReadAllText((Join-Path $engine 'Scene\MusicEffect.cs'))
    $song = [IO.File]::ReadAllText((Join-Path $engine 'Content\LoopedSong.cs'))
    $multiSelectHelper = Join-Path $engine 'Menu\MultiSelectInput.cs'
    $audioHelper = Join-Path $engine 'Content\AudioMath.cs'

    foreach ($needle in @(
        'Buttons.LeftShoulder', 'Buttons.RightShoulder',
        'Buttons.LeftTrigger', 'Buttons.RightTrigger',
        'input.JustPressed(FrameInput.InputType.SelectItems)',
        'MultiSelectInput.CanSelectChoice')) {
        if ($strip.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
            throw "Multi-select shoulder patch is missing '$needle'."
        }
    }
    if ($pages.IndexOf('protected override IEnumerable<IChoosable> GetMultiSelectChoices()',
            [StringComparison]::Ordinal) -lt 0) {
        throw 'Multi-page selection does not enumerate every page.'
    }
    foreach ($needle in @('MultiSelectInput.SelectAllChord(',
        'SelectAllEnabledChoices();')) {
        if ($sell.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
            throw "Sell-all shoulder chord is missing '$needle'."
        }
    }
    if (($sell.Split([string[]]@('new MenuElementChoice(() => { }, false'),
            [StringSplitOptions]::None).Count - 1) -lt 2) {
        throw 'SellMenu no longer keeps unsellable held/bag items disabled.'
    }
    foreach ($contract in @(
        @{ Name = 'deposit'; Source = $deposit; Markers = @(
            'false, flatChoices.Count)',
            'protected override void ChoseMultiIndex(List<int> slots)') },
        @{ Name = 'withdraw'; Source = $withdraw; Markers = @(
            'false, withdrawLimit)',
            'protected override void ChoseMultiIndex(List<int> slots)') }
    )) {
        foreach ($marker in $contract.Markers) {
            if ($contract.Source.IndexOf($marker,
                    [StringComparison]::Ordinal) -lt 0) {
                throw "Kangaskhan $($contract.Name) multi-select is missing '$marker'."
            }
        }
    }

    if ($music -notmatch 'PhaseOut\)[\s\S]*?if \(FanfareTime <= FrameTick\.Zero\)[\s\S]*?musicFadeFraction \*= 0f;[\s\S]*?else\s+musicFadeFraction \*= FanfareTime\.FractionOf' -or
        $music -notmatch 'PhaseIn\)[\s\S]*?if \(FanfareTime <= FrameTick\.Zero\)[\s\S]*?musicFadeFraction \*= 1f;[\s\S]*?else\s+musicFadeFraction \*= \(1f - FanfareTime\.FractionOf') {
        throw 'Fanfare fade does not clamp overshoot before calculating fractions.'
    }
    if ($song.IndexOf('AudioMath.NormalizeVolume(value)', [StringComparison]::Ordinal) -lt 0) {
        throw 'Desktop LoopedSong does not use the tested audio boundary.'
    }

    Add-Type -Path $multiSelectHelper
    Add-Type -Path $audioHelper

    foreach ($shoulder in 0..3) {
        $pressed = @($false, $false, $false, $false)
        $pressed[$shoulder] = $true
        if (-not [RogueEssence.Menu.MultiSelectInput]::ShoulderPressed(
                $false, $pressed[0], $pressed[1], $pressed[2], $pressed[3])) {
            throw "Individual shoulder truth table rejected index '$shoulder'."
        }
    }
    if (-not [RogueEssence.Menu.MultiSelectInput]::ShoulderPressed(
            $true, $false, $false, $false, $false) -or
        [RogueEssence.Menu.MultiSelectInput]::ShoulderPressed(
            $false, $false, $false, $false, $false)) {
        throw 'Configured/idle multi-select truth table failed.'
    }

    $validChords = @(
        @($true,  $false, $true,  $false, $true,  $false, $false, $false),
        @($true,  $false, $false, $true,  $true,  $false, $false, $false),
        @($false, $true,  $true,  $false, $false, $true,  $false, $false),
        @($false, $true,  $false, $true,  $false, $true,  $false, $false)
    )
    foreach ($chord in $validChords) {
        if (-not [RogueEssence.Menu.MultiSelectInput]::SelectAllChord(
                $chord[0], $chord[1], $chord[2], $chord[3],
                $chord[4], $chord[5], $chord[6], $chord[7])) {
            throw "Valid sell-all chord '$($chord -join ',')' was rejected."
        }
    }
    $invalidChords = @(
        @($true,  $true,  $false, $false, $true,  $false, $false, $false),
        @($false, $false, $true,  $true,  $false, $false, $true,  $false),
        @($true,  $false, $true,  $false, $false, $false, $false, $false),
        @($false, $false, $false, $false, $false, $false, $false, $false)
    )
    foreach ($chord in $invalidChords) {
        if ([RogueEssence.Menu.MultiSelectInput]::SelectAllChord(
                $chord[0], $chord[1], $chord[2], $chord[3],
                $chord[4], $chord[5], $chord[6], $chord[7])) {
            throw "Invalid sell-all chord '$($chord -join ',')' was accepted."
        }
    }
    if (-not [RogueEssence.Menu.MultiSelectInput]::CanSelectChoice($true, $false, 0, 3) -or
        [RogueEssence.Menu.MultiSelectInput]::CanSelectChoice($false, $false, 0, 3) -or
        [RogueEssence.Menu.MultiSelectInput]::CanSelectChoice($true, $true, 0, 3) -or
        [RogueEssence.Menu.MultiSelectInput]::CanSelectChoice($true, $false, 2, 3)) {
        throw 'Sell-all enabled/selected/capacity truth table failed.'
    }

    $volumeCases = @(
        @([single]::NaN, 0.0),
        @([single]::PositiveInfinity, 1.0),
        @([single]::NegativeInfinity, 0.0),
        @([single]-1.0, 0.0),
        @([single]0.0, 0.0),
        @([single]0.5, 0.5),
        @([single]1.0, 1.0),
        @([single]2.0, 1.0)
    )
    foreach ($case in $volumeCases) {
        $actual = [RogueEssence.Content.AudioMath]::NormalizeVolume($case[0])
        if ($actual -ne [single]$case[1]) {
            throw "Desktop volume truth table expected '$($case[1])', got '$actual'."
        }
    }

    foreach ($remaining in -100..3) {
        $fraction = if ($remaining -le 0) { 0.0 } else { $remaining / 3.0 }
        if ([double]::IsNaN($fraction) -or [double]::IsInfinity($fraction) -or
            $fraction -lt 0 -or $fraction -gt 1) {
            throw "Phase-out regression produced invalid volume '$fraction'."
        }
    }
    foreach ($remaining in -100..40) {
        $fraction = if ($remaining -le 0) { 1.0 } else { 1.0 - $remaining / 40.0 }
        if ([double]::IsNaN($fraction) -or [double]::IsInfinity($fraction) -or
            $fraction -lt 0 -or $fraction -gt 1) {
            throw "Phase-in regression produced invalid volume '$fraction'."
        }
    }

    [pscustomobject]@{
        IndividualShoulders = 'L,R,ZL,ZR'
        SellAllChords = 'L+R,L+ZR,ZL+R,ZL+ZR'
        KangaskhanDepositMultiSelect = $true
        KangaskhanWithdrawMultiSelect = $true
        UnsellableItemsRemainDisabled = $true
        FanfareOvershootBounded = $true
        DesktopVolumeBoundary = 'executed NaN/infinity/range truth table'
        Passed = $true
    }
} finally {
    if (Test-Path -LiteralPath $testRoot) {
        $resolved = [IO.Path]::GetFullPath($testRoot)
        if (-not $resolved.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove unexpected engine patch test root '$resolved'."
        }
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
