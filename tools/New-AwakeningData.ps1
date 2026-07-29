[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64-eota-v6-full-20260720',
    [string]$QuestRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss')
)

$ErrorActionPreference = 'Stop'

function Read-Json([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Required awakening template is missing: $Path"
    }
    return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8) | ConvertFrom-Json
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
    foreach ($key in $Properties.Keys) {
        $value[$key] = $Properties[$key]
    }
    return [pscustomobject][ordered]@{
        Key = [pscustomobject][ordered]@{ str = @($Priority) }
        Value = [pscustomobject]$value
    }
}

$itemPath = Join-Path $RuntimeRoot 'Data\Item\seed_joy.json'
$statusPath = Join-Path $RuntimeRoot 'Data\Status\sure_shot.json'
$item = Read-Json $itemPath
$status = Read-Json $statusPath

$item.Object.Name.DefaultText = 'Empowerment Seed'
$item.Object.Name.LocalTexts = [pscustomobject][ordered]@{
    de = 'Erkenntnissamen'
}
$pokemonName = 'Pok' + [char]0x00E9 + 'mon'
$item.Object.Desc.DefaultText = 'A rare seed that awakens a ' + $pokemonName +
    ' until it faints or gains a bad status.'
$item.Object.Desc.LocalTexts = [pscustomobject][ordered]@{
    de = 'Ein seltener Samen, der ein ' + $pokemonName +
        ' bis zum K. o. oder einem negativen Status erwachen l' +
        [char]0x00E4 + 'sst.'
}
$item.Object.Released = $true
$item.Object.Comment = 'EOTA: DX-style Awakening seed; never sold in shops.'
$item.Object.Price = 125
$item.Object.UseEvent.OnHits = @(
    (Event 0 'RogueEssence.Dungeon.BattleScriptEvent, RogueEssence' @{
        Script = 'EotaApplyAwakening'
        ArgTable = '{}'
    }),
    (Event 1 'PMDC.Dungeon.RestoreBellyEvent, PMDC' @{
        BoostAnims = @()
        Heal = 3
        Msg = $false
        AddMaxBelly = 0
        NeedFullBelly = $false
    })
)

$status.Object.Name.DefaultText = 'Awakened'
$status.Object.Name.LocalTexts = [pscustomobject][ordered]@{
    de = 'Erwacht'
}
$status.Object.Desc.DefaultText =
    'Moves never miss and unfavorable type matchups are neutralized. A bad status or fainting ends the awakening.'
$status.Object.Desc.LocalTexts = [pscustomobject][ordered]@{
    de = 'Attacken verfehlen nie und ung' + [char]0x00FC +
        'nstige Typenverh' + [char]0x00E4 +
        'ltnisse werden neutralisiert. Ein negativer Status oder K. o. beendet das Erwachen.'
}
$status.Object.Released = $true
$status.Object.Comment = 'EOTA: persistent DX-style Awakening lifecycle.'
$status.Object.MenuName = $true
$status.Object.CarryOver = $true
$status.Object.StatusStates = @()
$status.Object.OnStatusAdds = @(
    (Event 0 'RogueEssence.Dungeon.StatusScriptEvent, RogueEssence' @{
        Script = 'EotaAwakeningStatusAdded'
        ArgTable = '{}'
    }),
    (Event 100 'RogueEssence.Dungeon.StatusScriptEvent, RogueEssence' @{
        Script = 'EotaAwakeningBadStatusAdded'
        ArgTable = '{}'
    })
)
$status.Object.OnStatusRemoves = @(
    (Event 0 'RogueEssence.Dungeon.StatusScriptEvent, RogueEssence' @{
        Script = 'EotaAwakeningStatusRemoved'
        ArgTable = '{}'
    })
)
$status.Object.OnMapStarts = @(
    (Event 0 'RogueEssence.Dungeon.SingleCharScriptEvent, RogueEssence' @{
        Script = 'EotaAwakeningMapStart'
        ArgTable = '{}'
    })
)
$status.Object.OnDeaths = @(
    (Event 0 'RogueEssence.Dungeon.SingleCharScriptEvent, RogueEssence' @{
        Script = 'EotaAwakeningDeath'
        ArgTable = '{}'
    })
)
$status.Object.OnTurnEnds = @()
$status.Object.OnActions = @(
    (Event 0 'PMDC.Dungeon.SureShotEvent, PMDC')
)
$status.Object.UserElementEffects = @(
    (Event 0 'PMDC.Dungeon.NoImmunityEvent, PMDC'),
    (Event 1 'PMDC.Dungeon.NoResistanceEvent, PMDC')
)

$itemTarget = Join-Path $QuestRoot 'Data\Item\seed_empowerment.json'
$statusTarget = Join-Path $QuestRoot 'Data\Status\eota_awakened.json'
Write-Json $itemTarget $item
Write-Json $statusTarget $status

$baseItemIndex = Read-Json (Join-Path $RuntimeRoot 'Data\Item\index.idx')
$baseStatusIndex = Read-Json (Join-Path $RuntimeRoot 'Data\Status\index.idx')
$questItemIndex = Read-Json (Join-Path $QuestRoot 'Data\Item\index.idx')
$questStatusIndexPath = Join-Path $QuestRoot 'Data\Status\index.idx'
$questStatusIndex = if (Test-Path -LiteralPath $questStatusIndexPath) {
    Read-Json $questStatusIndexPath
} else {
    [pscustomobject][ordered]@{
        Version = '0.8.12.0'
        Object = [pscustomobject][ordered]@{
            '$type' = 'System.Collections.Generic.Dictionary`2[[System.String, System.Private.CoreLib],[RogueEssence.Data.EntrySummary, RogueEssence]], System.Private.CoreLib'
        }
    }
}

$itemSummary = $baseItemIndex.Object.seed_joy | ConvertTo-Json -Depth 100 |
    ConvertFrom-Json
$itemSummary.Name = $item.Object.Name
$itemSummary.Released = $true
$itemSummary.Comment = $item.Object.Comment
$itemSummary.SortOrder = 7
$questItemIndex.Object | Add-Member -Force -NotePropertyName seed_empowerment `
    -NotePropertyValue $itemSummary

$statusSummary = $baseStatusIndex.Object.sure_shot | ConvertTo-Json -Depth 100 |
    ConvertFrom-Json
$statusSummary.Name = $status.Object.Name
$statusSummary.Released = $true
$statusSummary.Comment = $status.Object.Comment
$questStatusIndex.Object | Add-Member -Force -NotePropertyName eota_awakened `
    -NotePropertyValue $statusSummary

Write-Json (Join-Path $QuestRoot 'Data\Item\index.idx') $questItemIndex
Write-Json $questStatusIndexPath $questStatusIndex

[pscustomobject]@{
    Item = $itemTarget
    Status = $statusTarget
    ItemIndex = Join-Path $QuestRoot 'Data\Item\index.idx'
    StatusIndex = $questStatusIndexPath
    Passed = $true
}
