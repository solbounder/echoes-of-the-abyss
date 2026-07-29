[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$QuestRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss')
)

$ErrorActionPreference = 'Stop'
$sourceRoot = Join-Path $UpstreamRoot 'DumpAsset\Data\Tile'
$targetRoot = Join-Path $QuestRoot 'Data\Tile'
$sources = @(
    'stairs_go_up', 'stairs_go_down',
    'stairs_secret_up', 'stairs_secret_down',
    'stairs_exit_up', 'stairs_exit_down',
    'stairs_back_up', 'stairs_back_down'
)
$utf8 = [Text.UTF8Encoding]::new($false)

New-Item -ItemType Directory -Force -Path $targetRoot | Out-Null
$sourceIndex = ([IO.File]::ReadAllText(
    (Join-Path $sourceRoot 'index.idx'), $utf8) | ConvertFrom-Json).Object
$entries = [ordered]@{
    '$type' = 'System.Collections.Generic.Dictionary`2[[System.String, System.Private.CoreLib],[RogueEssence.Data.EntrySummary, RogueEssence]], System.Private.CoreLib'
}

foreach ($source in $sources) {
    $target = 'eota_mission_' + $source
    $document = [IO.File]::ReadAllText(
        (Join-Path $sourceRoot ($source + '.json')), $utf8) |
        ConvertFrom-Json
    $guard = [pscustomobject][ordered]@{
        Key = [pscustomobject][ordered]@{ str = @(-1) }
        Value = [pscustomobject][ordered]@{
            '$type' = 'RogueEssence.Dungeon.SingleCharScriptEvent, RogueEssence'
            Script = 'EotaMissionStairGuard'
            ArgTable = '{}'
        }
    }
    $document.Object.InteractWithTiles = @(
        $guard
        @($document.Object.InteractWithTiles)
    )
    $document.Object.Comment = 'EOTA mission guard; source=' + $source
    $json = $document | ConvertTo-Json -Depth 100
    [IO.File]::WriteAllText(
        (Join-Path $targetRoot ($target + '.json')),
        $json + [Environment]::NewLine, $utf8)
    $entries[$target] = $sourceIndex.PSObject.Properties[$source].Value
}

$index = [pscustomobject][ordered]@{
    Version = '0.8.12.0'
    Object = [pscustomobject]$entries
}
[IO.File]::WriteAllText(
    (Join-Path $targetRoot 'index.idx'),
    ($index | ConvertTo-Json -Depth 100) + [Environment]::NewLine, $utf8)

[pscustomobject]@{
    Tiles = $sources.Count
    Target = $targetRoot
    Passed = $true
}
