[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64-eota-v6-full-20260720',
    [string]$QuestRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss')
)

$ErrorActionPreference = 'Stop'

function Read-Json([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Required Special Skills template is missing: $Path"
    }
    return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8) |
        ConvertFrom-Json
}

function Write-Utf8NoBom([string]$Path, [string]$Text) {
    $directory = Split-Path -Parent $Path
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    $normalized = $Text.Replace("`r`n", "`n").TrimEnd() + "`n"
    [IO.File]::WriteAllText(
        $Path, $normalized, (New-Object Text.UTF8Encoding($false)))
}

function Write-Json([string]$Path, [object]$Value) {
    Write-Utf8NoBom $Path ($Value | ConvertTo-Json -Depth 100)
}

function Event([int]$Priority, [string]$Type, [hashtable]$Properties = @{}) {
    $value = [ordered]@{ '$type' = $Type }
    foreach ($key in $Properties.Keys) { $value[$key] = $Properties[$key] }
    return [pscustomobject][ordered]@{
        Key = [pscustomobject][ordered]@{ str = @($Priority) }
        Value = [pscustomobject]$value
    }
}

function New-Gummi(
    [object]$Template,
    [string]$Name,
    [string]$GermanName,
    [string]$Description,
    [string]$GermanDescription,
    [string]$Sprite,
    [int]$Price
) {
    $item = $Template | ConvertTo-Json -Depth 100 | ConvertFrom-Json
    $item.Object.Name.DefaultText = $Name
    $item.Object.Name.LocalTexts = [pscustomobject][ordered]@{ de = $GermanName }
    $item.Object.Desc.DefaultText = $Description
    $item.Object.Desc.LocalTexts =
        [pscustomobject][ordered]@{ de = $GermanDescription }
    $item.Object.Released = $true
    $item.Object.Comment =
        'EOTA: DX-style Special Skill Gummi; never sold in regular shops.'
    $item.Object.Sprite = $Sprite
    $item.Object.Price = $Price
    $item.Object.UseEvent.OnHits = @(
        (Event 0 'RogueEssence.Dungeon.BattleScriptEvent, RogueEssence' @{
            Script = 'EotaConsumeSpecialGummi'
            ArgTable = '{}'
        }),
        (Event 1 'PMDC.Dungeon.RestoreBellyEvent, PMDC' @{
            BoostAnims = @()
            Heal = 20
            Msg = $true
            AddMaxBelly = 0
            NeedFullBelly = $false
        })
    )
    return $item
}

$baseGummi = Read-Json (Join-Path $RuntimeRoot 'Data\Item\gummi_wonder.json')
$baseApple = Read-Json (Join-Path $RuntimeRoot 'Data\Item\food_apple.json')
$baseIndex = Read-Json (Join-Path $RuntimeRoot 'Data\Item\index.idx')
$questIndexPath = Join-Path $QuestRoot 'Data\Item\index.idx'
$questIndex = Read-Json $questIndexPath

$rainbow = New-Gummi $baseGummi 'Rainbow Gummi' 'Regenbogengummi' `
    'A colorful Gummi that permanently raises a random stat and may teach a Special Skill.' `
    ('Ein farbenfrohes Gummi, das einen zuf' + [char]228 +
        'lligen Wert dauerhaft erh' + [char]246 +
        'ht und eventuell einen Spezial-Skill lehrt.') `
    'Gummi_Magenta' 80
$dx = New-Gummi $baseGummi 'DX Gummi' 'DX-Gummi' `
    'A precious golden Gummi that permanently raises a random stat and always rolls a Special Skill.' `
    ('Ein kostbares goldenes Gummi, das einen zuf' + [char]228 +
        'lligen Wert dauerhaft erh' + [char]246 +
        'ht und immer einen Spezial-Skill auslost.') `
    'Gummi_Gold_2' 300

$tinyApple = $baseApple | ConvertTo-Json -Depth 100 | ConvertFrom-Json
$tinyApple.Object.Name.DefaultText = 'Tiny Apple'
$tinyApple.Object.Name.LocalTexts = [pscustomobject][ordered]@{
    de = 'Kleiner Apfel'
}
$tinyApple.Object.Desc.DefaultText =
    ('A tiny food item that fills the Pok' + [char]233 +
        'mon''s belly a little.')
$tinyApple.Object.Desc.LocalTexts = [pscustomobject][ordered]@{
    de = ('Ein winziger Apfel, der den Magen eines Pok' + [char]233 +
        'mon ein wenig f' + [char]252 + 'llt.')
}
$tinyApple.Object.Released = $true
$tinyApple.Object.Comment =
    'EOTA: Food Finder reward; never sold in regular shops.'
$tinyApple.Object.Price = 10
$tinyApple.Object.UseEvent.OnHits = @(
    (Event 0 'PMDC.Dungeon.RestoreBellyEvent, PMDC' @{
        BoostAnims = @()
        Heal = 25
        Msg = $true
        AddMaxBelly = 0
        NeedFullBelly = $false
    })
)

$items = [ordered]@{
    gummi_rainbow = [pscustomobject]@{
        Data = $rainbow
        Template = 'gummi_wonder'
        Sort = 8
    }
    gummi_dx = [pscustomobject]@{
        Data = $dx
        Template = 'gummi_gold'
        Sort = 9
    }
    food_tiny_apple = [pscustomobject]@{
        Data = $tinyApple
        Template = 'food_apple'
        Sort = 10
    }
}

foreach ($entry in $items.GetEnumerator()) {
    $id = $entry.Key
    $definition = $entry.Value
    Write-Json (Join-Path $QuestRoot "Data\Item\$id.json") $definition.Data
    $summary = $baseIndex.Object.($definition.Template) |
        ConvertTo-Json -Depth 100 | ConvertFrom-Json
    $summary.Name = $definition.Data.Object.Name
    $summary.Released = $true
    $summary.Comment = $definition.Data.Object.Comment
    $summary.SortOrder = $definition.Sort
    $questIndex.Object | Add-Member -Force -NotePropertyName $id `
        -NotePropertyValue $summary
}

Write-Json $questIndexPath $questIndex

[pscustomobject]@{
    Items = $items.Count
    Index = $questIndexPath
    Passed = $true
}
