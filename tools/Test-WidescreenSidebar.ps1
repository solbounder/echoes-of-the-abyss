[CmdletBinding()]
param(
    [string]$EngineAssembly = '',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$patchRoot = Join-Path $repoRoot 'patches\rogueessence'
$manifest = Get-Content -LiteralPath (Join-Path $patchRoot 'series.json') -Raw |
    ConvertFrom-Json
$patches = @($manifest.Patches)
if ($manifest.SchemaVersion -ne 1 -or $patches.Count -ne 15 -or
    [string]$patches[12].File -cne
        '0013-feat-add-Xatu-Resonance-Archive-capability.patch' -or
    [string]$patches[14].File -cne
        '0015-feat-add-registered-throwable-shortcut.patch') {
    throw 'EOTA sidebar, Special Skills, Resonance Archive, and gameplay input fixes are not integrated into the locked fifteen-patch series.'
}

$featureEntry = $patches[8]
$contractEntry = $patches[9]
$polishEntry = $patches[10]
if ([string]$featureEntry.File -cne
        '0009-feat-add-optional-widescreen-sidebar.patch' -or
    [string]$contractEntry.File -cne
        '0010-feat-require-EOTA-sidebar-runtime-contract.patch' -or
    [string]$polishEntry.File -cne
        '0011-fix-polish-sidebar-placement-and-options-flow.patch') {
    throw 'Integrated sidebar patches are not locked at positions 9, 10, and 11.'
}

$featurePath = Join-Path $patchRoot ([string]$featureEntry.File)
$contractPath = Join-Path $patchRoot ([string]$contractEntry.File)
$polishPath = Join-Path $patchRoot ([string]$polishEntry.File)
$featurePatch = [IO.File]::ReadAllText($featurePath)
$contractPatch = [IO.File]::ReadAllText($contractPath)
$polishPatch = [IO.File]::ReadAllText($polishPath)

foreach ($marker in @(
    'public enum SidebarMode', 'Off,', 'Move,', 'Duplicate',
    'public enum SidebarPosition', 'Left,', 'Right,', 'Split',
    'public enum SidebarWindowFormat', 'Classic,', 'Wide',
    'MinimumCombinedLogicalWidth = 80', 'MinimumSplitLogicalWidth = 96',
    'WideLogicalWidth = 427', 'SplitLogicalWidth = 512',
    'WidescreenSidebar.xml', 'Mode { get; set; } = SidebarMode.Move',
    'Position { get; set; } = SidebarPosition.Left',
    'WindowFormat { get; set; } = SidebarWindowFormat.Wide',
    'Mode = SidebarMode.Off', 'WindowFormat = SidebarWindowFormat.Classic',
    'GetGameScreenOffset()', 'mouseInGame', 'Matrix.CreateTranslation',
    'MoveOriginalHud', 'DrawSidebarMinimap',
    'MenuManager.Instance.MenuCount == 0',
    'SetSidebarObjective', 'ClearSidebarObjective',
    'SidebarManager.ClearObjective();', 'sidebar.de.resx',
    'DtdProcessing = DtdProcessing.Prohibit',
    'File.Replace(tempPath, path, null)', 'value.Substring(0, 256)',
    'Math.Max(1, bounds.Width - 6), 40)', 'y += 40')) {
    if ($featurePatch.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Integrated sidebar feature patch is missing contract marker: $marker"
    }
}
if ($contractPatch.IndexOf('return 2;', [StringComparison]::Ordinal) -lt 0) {
    throw 'Integrated sidebar runtime-contract patch does not require contract 2.'
}
$specialPatch = [IO.File]::ReadAllText((Join-Path $patchRoot `
    '0012-feat-support-EOTA-special-skill-runtime-contracts.patch'))
if ($specialPatch.IndexOf('return 3;', [StringComparison]::Ordinal) -lt 0) {
    throw 'Special Skill runtime patch does not require contract 3.'
}
foreach ($marker in @(
    'internal readonly struct SidebarRegionPlan',
    '+                DrawSidebarRegion(spriteBatch, right, layout.EffectivePosition, false, alpha, muted);',
    '-            DrawPanel(spriteBatch, bounds, alpha);',
    'public class SidebarSettingsMenu : BaseSettingsMenu',
    'new SidebarSettingsMenu()',
    '-            SetupSidebarSettingsPage();')) {
    if ($polishPatch.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Integrated sidebar polish patch is missing behavior marker: $marker"
    }
}

$featurePanelCount = [regex]::Matches(
    $featurePatch, 'DrawPanel\(spriteBatch, bounds, alpha\);').Count
$removedPanelCount = [regex]::Matches(
    $polishPatch, '(?m)^-\s+DrawPanel\(spriteBatch, bounds, alpha\);$').Count
$addedPanelCount = [regex]::Matches(
    $polishPatch, '(?m)^\+\s+DrawPanel\(spriteBatch, bounds, alpha\);$').Count
if ($featurePanelCount -ne 3 -or $removedPanelCount -ne 1 -or
    $addedPanelCount -ne 0) {
    throw 'Sidebar polish must remove only the outer frame and preserve the objective/map panels.'
}

$featurePatchId = ((Get-Content -LiteralPath $featurePath -Raw |
    & git patch-id --stable) -split '\s+')[0]
$polishPatchId = ((Get-Content -LiteralPath $polishPath -Raw |
    & git patch-id --stable) -split '\s+')[0]
if ($featurePatchId -notmatch '^[0-9a-f]{40}$' -or
    $polishPatchId -notmatch '^[0-9a-f]{40}$') {
    throw 'Unable to calculate stable integrated sidebar patch IDs.'
}

function Get-Layout(
    [int]$BackWidth,
    [int]$GameWidth,
    [int]$Zoom,
    [string]$Mode,
    [string]$Position
) {
    $slack = [Math]::Max(0, $BackWidth - $GameWidth)
    if ($Mode -eq 'Off' -or [int]($slack / $Zoom) -lt 80) {
        return @{
            Usable = $false
            X = [int]($slack / 2)
            Left = 0
            Right = 0
            Effective = $Position
        }
    }
    if ($Position -eq 'Split') {
        $left = [int]($slack / 2)
        $right = $slack - $left
        if ([int]($left / $Zoom) -ge 96 -and
            [int]($right / $Zoom) -ge 96) {
            return @{
                Usable = $true
                X = $left
                Left = $left
                Right = $right
                Effective = 'Split'
            }
        }
        return @{
            Usable = $true
            X = $slack
            Left = $slack
            Right = 0
            Effective = 'Left'
        }
    }
    if ($Position -eq 'Left') {
        return @{
            Usable = $true
            X = $slack
            Left = $slack
            Right = 0
            Effective = 'Left'
        }
    }
    return @{
        Usable = $true
        X = 0
        Left = 0
        Right = $slack
        Effective = 'Right'
    }
}

$classic = Get-Layout 960 960 3 Move Left
$left = Get-Layout 1281 960 3 Move Left
$right = Get-Layout 1281 960 3 Move Right
$fallback = Get-Layout 1281 960 3 Move Split
$split = Get-Layout 1536 960 3 Move Split
$off = Get-Layout 1281 960 3 Off Left
if ($classic.Usable -or $classic.X -ne 0) {
    throw 'Classic 4:3 fallback layout failed.'
}
if (-not $left.Usable -or $left.X -ne 321 -or $left.Left -ne 321) {
    throw 'Left layout failed.'
}
if (-not $right.Usable -or $right.X -ne 0 -or $right.Right -ne 321) {
    throw 'Right layout failed.'
}
if ($fallback.Effective -ne 'Left' -or $fallback.X -ne 321) {
    throw 'Split minimum-width fallback failed.'
}
if ($split.Effective -ne 'Split' -or $split.Left -ne 288 -or
    $split.Right -ne 288) {
    throw 'Usable split layout failed.'
}
if ($off.Usable -or $off.X -ne 160) {
    throw 'Off mode centering failed.'
}

$compiledHarness = $false
if (-not [string]::IsNullOrWhiteSpace($EngineAssembly)) {
    $assemblyPath = [IO.Path]::GetFullPath($EngineAssembly)
    if (-not (Test-Path -LiteralPath $assemblyPath -PathType Leaf)) {
        throw "Engine assembly does not exist: $assemblyPath"
    }
    if (-not (Test-Path -LiteralPath $DotNet -PathType Leaf)) {
        $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
    }
    & $DotNet run --project (Join-Path $repoRoot `
        'tests\Eota.SidebarLayoutSmoke\Eota.SidebarLayoutSmoke.csproj') `
        --configuration Release -- $assemblyPath | Out-Host
    if ($LASTEXITCODE -ne 0) {
        throw 'Compiled integrated sidebar engine harness failed.'
    }
    $compiledHarness = $true
}

foreach ($resource in @(
    'sidebar\Strings\sidebar.resx',
    'sidebar\Strings\sidebar.de.resx')) {
    [xml]$xml = Get-Content -LiteralPath (Join-Path $repoRoot $resource) -Raw
    if (@($xml.root.data).Count -lt 18) {
        throw "Sidebar resource is incomplete: $resource"
    }
}

[pscustomobject]@{
    EotaPatches = $patches.Count
    SidebarPatchPositions = '9, 10, 11'
    Positions = 'Left, Right, Split with fallback'
    Modes = 'Off, Move, Duplicate'
    CompiledEngineHarness = $compiledHarness
    FeaturePatchId = $featurePatchId
    PolishPatchId = $polishPatchId
    RuntimeContract = 3
    Passed = $true
}
