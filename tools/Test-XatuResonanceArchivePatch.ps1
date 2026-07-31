[CmdletBinding()]
param([string]$Root = '')

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($Root)) {
    $Root = Split-Path -Parent $PSScriptRoot
}
$patch = Join-Path $Root `
    'patches\rogueessence\0013-feat-add-Xatu-Resonance-Archive-capability.patch'
if (-not (Test-Path -LiteralPath $patch)) {
    throw 'Missing Xatu Resonance Archive patch 0013.'
}
$text = [IO.File]::ReadAllText($patch)
foreach ($needle in @(
    'class XatuResonanceArchiveMenu',
    'HasEotaPresentationCapability',
    'xatu_resonance_archive_v1',
    'OpenXatuResonanceArchive',
    'WaitXatuResonanceArchive',
    'MenuManager.Instance.ProcessMenuCoroutine',
    'WrapText(odds, Bounds.Width - 24)',
    'WrapText(archive, Bounds.Width - 24)',
    'private const int LINES_PER_PAGE = 8',
    'Dir8.Left',
    'Dir8.Right',
    '"< " + (page + 1) + "/" + PageCount() + " >"')) {
    if (-not $text.Contains($needle)) {
        throw "Patch 0013 is missing '$needle'."
    }
}
foreach ($forbidden in @(
    'XatuGacha', 'xatu_gacha', 'AddCard(', 'AdvanceAnimation',
    'GetXatuGachaIntent', 'reducedFlash', 'LuaTable',
    'MathUtils.Rand', 'SaveLua', 'GroundSave')) {
    if ($text.Contains($forbidden)) {
        throw "Archive patch contains forbidden gameplay/reveal marker '$forbidden'."
    }
}
$contractPatch = [IO.File]::ReadAllText((Join-Path $Root `
    'patches\rogueessence\0012-feat-support-EOTA-special-skill-runtime-contracts.patch'))
if (-not $contractPatch.Contains('return 3;') -or
    $text.Contains('GetEotaRuntimeContract')) {
    throw 'Resonance Archive capability must retain runtime contract 3.'
}
[pscustomobject]@{
    Capability = 'xatu_resonance_archive_v1'
    Boundary = 'copied strings; presentation-only'
    Paging = 'bounded eight-line pages'
    CardReveal = 'absent'
    RuntimeContract = 3
    Passed = $true
}
