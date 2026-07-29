[CmdletBinding()]
param([string]$Root = (Join-Path $PSScriptRoot '..'))

$ErrorActionPreference = 'Stop'
$patch = Join-Path $Root 'patches\rogueessence\0013-feat-add-Xatu-gacha-presentation-capability.patch'
if (-not (Test-Path -LiteralPath $patch)) { throw 'Missing Xatu engine patch 0013.' }
$text = Get-Content -LiteralPath $patch -Raw
foreach ($needle in @('class XatuGachaMenu', 'HasEotaPresentationCapability', 'xatu_gacha_ui_v1', 'OpenXatuGacha', 'WaitXatuGacha', 'GetXatuGachaIntent', 'MenuManager.Instance.ProcessMenuCoroutine', 'AddCard(card1, rarity1)', 'String.IsNullOrWhiteSpace(card)', 'reducedFlash', 'AdvanceAnimation', 'Color.Lerp', 'MenuText.BreakIntoLines', 'Replace("[br]", "\n")', 'PageCount()', 'Dir8.Left', 'Dir8.Right', '"< " + (textPage + 1) + "/" + PageCount() + " >"')) {
    if (-not $text.Contains($needle)) { throw "Patch 0013 is missing '$needle'." }
}
if ($text.Contains('LuaTable')) { throw 'Xatu gacha patch must not retain or accept LuaTable data.' }
if ($text.Contains('MathUtils.Rand') -or $text.Contains('SaveLua') -or $text.Contains('GroundSave')) { throw 'Xatu gacha patch must remain presentation-only.' }
foreach ($rarity in @('"common"', '"uncommon"', '"rare"', '"epic"', '"mythic"')) { if (-not $text.Contains($rarity)) { throw "Missing exact rarity ID $rarity." } }
foreach ($shape in @('return "o"', 'return "+"', 'return "^"', 'return "#"', 'return "*"')) { if (-not $text.Contains($shape)) { throw "Missing color-independent rarity shape $shape." } }
foreach ($englishCopy in @('Confirm:', 'Back:', 'Five-card', 'CRYSTAL', 'Unavailable')) { if ($text.Contains($englishCopy)) { throw "Hardcoded UI copy '$englishCopy' is not allowed." } }
$contractPatch = Get-Content -LiteralPath (Join-Path $Root 'patches\rogueessence\0012-feat-support-EOTA-special-skill-runtime-contracts.patch') -Raw
if (-not $contractPatch.Contains('return 3;') -or $text.Contains('GetEotaRuntimeContract')) { throw 'Xatu gacha capability must retain runtime contract 3.' }
$hardeningPatch = Join-Path $Root 'patches\rogueessence\0014-fix-harden-Xatu-gacha-presentation.patch'
if (-not (Test-Path -LiteralPath $hardeningPatch)) { throw 'Missing Xatu engine hardening patch 0014.' }
$hardening = Get-Content -LiteralPath $hardeningPatch -Raw
foreach ($needle in @(
    'int maxChars = Math.Max(12, width / 7)',
    'titleText.Color = reducedFlash',
    'effectTop.SetText',
    'effectBottom.SetText',
    '18 + rarityLevel * 5',
    'new string(''*'', level * 2 + 3)')) {
    if (-not $hardening.Contains($needle)) {
        throw "Patch 0014 is missing '$needle'."
    }
}
if ($hardening -match '(?m)^\+.*MenuText\.BreakIntoLines') {
    throw 'Patch 0014 must not add the constructor-time global font wrapper.'
}
Write-Host 'Xatu gacha patches validate five exact rarity mappings, runtime-safe wrapping, rarity-scaled effects, reduced flash, scalar DTO boundary, intent-only output, and contract 3.'
