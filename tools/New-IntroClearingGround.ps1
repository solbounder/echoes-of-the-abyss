[CmdletBinding()]
param(
    [string]$OutputPath,
    [switch]$ResetCanonical,
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$BackupRoot = 'C:\src\pmd-eota\backups\intro-clearing-generator'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$canonical = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Ground\eota_intro_clearing.rsground'
$source = Join-Path ([IO.Path]::GetFullPath($UpstreamRoot)) 'DumpAsset\Data\Ground\forest_camp.rsground'
$sourceHash = 'A6B7F087F145A462BAD93CD80E9766FAFE112218149324CF6B09C5ECD3E17E03'

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $OutputPath = if ($ResetCanonical) { $canonical } else {
        Join-Path $repoRoot 'artifacts\intro-clearing-scaffold\eota_intro_clearing.rsground'
    }
}
$output = [IO.Path]::GetFullPath($OutputPath)
if ($output -ieq [IO.Path]::GetFullPath($canonical) -and -not $ResetCanonical) {
    throw 'The versioned intro clearing is editor-owned production data. Use -ResetCanonical only for an intentional reset.'
}
if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before generating the Intro Clearing ground map.'
}
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
    throw "Pinned Origins Forest Camp source not found at '$source'."
}
$actualSourceHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
if ($actualSourceHash -cne $sourceHash) {
    throw "Pinned Origins Forest Camp hash mismatch. Expected '$sourceHash', got '$actualSourceHash'."
}
if ($ResetCanonical -and (Test-Path -LiteralPath $canonical)) {
    $backup = Join-Path ([IO.Path]::GetFullPath($BackupRoot)) (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
    New-Item -ItemType Directory -Force -Path $backup | Out-Null
    Copy-Item -LiteralPath $canonical -Destination (Join-Path $backup 'source-before-reset.rsground')
}

function New-Character([string]$name, [string]$species, [int]$x, [int]$y) {
    [ordered]@{
        Direction = 4; IsInteracting = $false; AIEnabled = $false; EntName = $name; EntEnabled = $true
        EntOrder = 0; InteractOrder = 0; serializationLoc = [ordered]@{ X = $x; Y = $y }
        serializationHeight = 0; serializationDir = 4; triggerType = 0; '<AI>k__BackingField' = $null
        Data = [ordered]@{
            Nickname = ''; OriginalUUID = ''; OriginalTeam = ''
            BaseForm = [ordered]@{ Species = $species; Form = 0; Skin = 'normal'; Gender = 0 }
            Level = 0; EXP = 0; MaxHPBonus = 0; AtkBonus = 0; DefBonus = 0; MAtkBonus = 0; MDefBonus = 0; SpeedBonus = 0
            BaseSkills = @([ordered]@{ SkillNum = ''; Charges = 0; CanForget = $true },[ordered]@{ SkillNum = ''; Charges = 0; CanForget = $true },[ordered]@{ SkillNum = ''; Charges = 0; CanForget = $true },[ordered]@{ SkillNum = ''; Charges = 0; CanForget = $true })
            BaseIntrinsics = @(''); FormIntrinsicSlot = -1; Relearnables = [ordered]@{}; Discriminator = 0; MetAt = ''
            MetLoc = [ordered]@{ ID = ''; StructID = [ordered]@{ Segment = -1; ID = -1 }; EntryPoint = -1 }
            DefeatAt = ''; DefeatLoc = [ordered]@{ ID = ''; StructID = [ordered]@{ Segment = -1; ID = -1 }; EntryPoint = -1 }
            IsFounder = $false; IsPartner = $false; NameLocked = $false; IsFavorite = $false; Unrecruitable = $false; ActionEvents = @(); ScriptVars = $null
        }
        CollisionDisabled = $false; Collider = [ordered]@{ X = $x; Y = $y; Width = 16; Height = 16 }
    }
}
function New-Marker([string]$name, [int]$x, [int]$y) {
    [ordered]@{ EntName = $name; Direction = 4; EntEnabled = $true; EntOrder = 0; InteractOrder = 0; triggerType = 0; Collider = [ordered]@{ X = $x; Y = $y; Width = 16; Height = 16 } }
}

# ForestCampSecret occupies the upper-right 16x12 tile region of the pinned
# Origins Forest Camp.  At TexSize 3 this becomes a 384x288 pixel clearing
# backed by a 48x36 collision grid.  The original top exit is retained.
$sourceMap = (Get-Content -LiteralPath $source -Raw | ConvertFrom-Json).Object
$sourceTileX = 22
$sourceTileY = 0
$tileWidth = 16
$tileHeight = 12
$texSize = 3
$collisionWidth = $tileWidth * $texSize
$collisionHeight = $tileHeight * $texSize
$sourceCollisionX = $sourceTileX * $texSize
$sourceCollisionY = $sourceTileY * $texSize

$layers = @()
for ($layerIndex = 0; $layerIndex -lt $sourceMap.Layers.Count; $layerIndex++) {
    $sourceLayer = $sourceMap.Layers[$layerIndex]
    $tiles = @()
    for ($x = 0; $x -lt $tileWidth; $x++) {
        $column = @()
        for ($y = 0; $y -lt $tileHeight; $y++) {
            $column += $sourceLayer.Tiles[$sourceTileX + $x][$sourceTileY + $y]
        }
        $tiles += ,$column
    }
    $layers += [ordered]@{
        Name = if ($layerIndex -eq 0) { 'eota_intro_forest' } else { 'eota_intro_foreground' }
        Layer = $sourceLayer.Layer
        Visible = $true
        Tiles = $tiles
    }
}

$obstacles = @()
for ($x = 0; $x -lt $collisionWidth; $x++) {
    $column = @()
    for ($y = 0; $y -lt $collisionHeight; $y++) {
        $sourceWall = $sourceMap.obstacles[$sourceCollisionX + $x][$sourceCollisionY + $y]
        $column += [ordered]@{
            Bounds = [ordered]@{ X = $x * 8; Y = $y * 8; Width = 8; Height = 8 }
            Tags = $sourceWall.Tags
        }
    }
    $obstacles += ,$column
}

$map = [ordered]@{
    Version = '0.8.12.0'
    Object = [ordered]@{
        '$type' = 'RogueEssence.Ground.GroundMap, RogueEssence'; TexSize = $texSize
        Name = [ordered]@{ DefaultText = 'Hidden Forest Clearing'; LocalTexts = [ordered]@{ de = 'Verborgene Waldlichtung' } }
        Released = $true
        Comment = "EOTA intro clearing cropped from Origins ForestCampSecret at pinned forest_camp SHA256 $sourceHash. Keep eota_intro_* markers and actor names."
        rand = $sourceMap.rand
        Status = [ordered]@{}
        Background = $sourceMap.Background
        BlankBG = $sourceMap.BlankBG
        obstacles = $obstacles
        Layers = $layers
        AssetName = 'eota_intro_clearing'; Music = ''; EdgeView = 1; NoSwitching = $true
        ViewCenter = $null; ViewOffset = [ordered]@{ X = 0; Y = 0 }; ActiveChar = $null
        Decorations = @([ordered]@{ Name = 'eota_intro_forest_decorations'; Layer = 0; Visible = $true; Anims = @() })
        Entities = @([ordered]@{
            Name = 'eota_intro_scene'; Visible = $true
            MapChars = @(
                (New-Character 'eota_intro_celebi' 'celebi' 288 144)
            )
            GroundObjects = @()
            Spawners = @()
            Markers = @(
                (New-Marker 'eota_intro_entrance' 208 176),
                (New-Marker 'eota_intro_player_found' 208 176),
                (New-Marker 'eota_intro_celebi_start' 288 144),
                (New-Marker 'eota_intro_departure' 224 80)
            )
        })
    }
}
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $output) | Out-Null
$map | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $output -Encoding utf8
[pscustomobject]@{
    Asset = 'eota_intro_clearing'
    Source = $source
    SourceSHA256 = $sourceHash
    Size = '384x288'
    Tiles = '16x12 at TexSize 3'
    CollisionCells = '48x36'
    Exit = 'top'
    Output = $output
    CanonicalReset = [bool]$ResetCanonical
    BackupDirectory = if ($ResetCanonical) { $backup } else { $null }
}
