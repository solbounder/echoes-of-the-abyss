[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$rulesPath = Join-Path $scriptRoot 'evolution_rules.lua'
$menuPath = Join-Path $scriptRoot 'evolution_menu.lua'
$facilitiesPath = Join-Path $scriptRoot 'facilities.lua'
$stringPaths = @(
    (Join-Path $scriptRoot 'ground\eota_echohaven\strings.resx'),
    (Join-Path $scriptRoot 'ground\eota_echohaven\strings.de.resx')
)

foreach ($path in @($rulesPath, $menuPath, $facilitiesPath) + $stringPaths) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Evolution UI artifact is missing: $path"
    }
}

$rules = Get-Content -LiteralPath $rulesPath -Raw
$menu = Get-Content -LiteralPath $menuPath -Raw
$facilities = Get-Content -LiteralPath $facilitiesPath -Raw
foreach ($marker in @('FALLBACK_LEVEL = 30',
        'PRICE_FIRST_OF_THREE = 2500', 'PRICE_SINGLE = 5000',
        'PRICE_FINAL_OF_THREE = 7500', "kind == 'EvoLevel'",
        "kind == 'EvoItem'", 'if is_hard(detail)')) {
    if ($rules.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Simplified evolution rules are missing marker: $marker"
    }
}
foreach ($marker in @('ScriptableMultiPageMenu(', 'SummaryMenu(',
        'overall_ready(option)', 'Evolution_Menu_Required_Level',
        'Evolution_Menu_Required_Items', 'Evolution_Menu_Price')) {
    if ($menu.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Evolution menu is missing marker: $marker"
    }
}
foreach ($marker in @('EvolutionRules.GetOptions(member)',
        'EvolutionMenu.Select(member, options, 1)',
        'GAME:RemoveFromPlayerMoney(current.Price)',
        'RogueEssence.Content.FlashEmitter()',
        "GAME:PromoteCharacter(member, branch, '')",
        "GROUND:Unhide('PLAYER')", 'GAME:CutsceneMode(false)',
        'if not scene_ok then error(scene_error) end')) {
    if ($facilities.IndexOf($marker, [StringComparison]::Ordinal) -lt 0) {
        throw "Evolution transaction/animation is missing marker: $marker"
    }
}

$requiredKeys = @(
    'Evolution_No_Money', 'Evolution_Menu_Title',
    'Evolution_Menu_List_Entry', 'Evolution_Menu_Ready_Tag',
    'Evolution_Menu_Missing_Tag', 'Evolution_Menu_Header',
    'Evolution_Menu_Current', 'Evolution_Menu_Level',
    'Evolution_Menu_Target', 'Evolution_Menu_Conditions',
    'Evolution_Menu_Required_Level', 'Evolution_Menu_Required_Level_None',
    'Evolution_Menu_Required_Items', 'Evolution_Menu_Required_Items_None',
    'Evolution_Menu_Price', 'Evolution_Menu_Status',
    'Evolution_Menu_Status_Ready', 'Evolution_Menu_Status_Missing',
    'Evolution_Menu_Controls', 'Evolution_Menu_Page_Hint'
)
foreach ($path in $stringPaths) {
    [xml]$document = Get-Content -LiteralPath $path -Raw
    $names = @($document.root.data | ForEach-Object { [string]$_.name })
    foreach ($key in $requiredKeys) {
        if ($names -cnotcontains $key) {
            throw "Evolution resource $key is missing from $path"
        }
    }
    $storage = $document.root.data |
        Where-Object { $_.name -ceq 'Facility_Storage_Welcome' } |
        Select-Object -First 1
    if ([string]$storage.value -notmatch 'L/R' -or
        [string]$storage.value -notmatch 'ZL/ZR') {
        throw "Storage shoulder hint is missing from $path"
    }
}

[pscustomobject]@{
    SimplifiedRules = $true
    PriceModel = '2500/5000/7500'
    WhiteFlash = $true
    Locales = 2
    Passed = $true
}
