[CmdletBinding()]
param(
    [string]$ManifestPath,
    [string]$QuestRoot,
    [string]$TileName = 'EOTA_Abyss_Concept'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if (!$ManifestPath) { $ManifestPath = Join-Path $repoRoot 'assets\source\abyss-map\route.json' }
if (!$QuestRoot) { $QuestRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss' }

function Read-Json([string]$Path) {
    return [IO.File]::ReadAllText([IO.Path]::GetFullPath($Path), [Text.Encoding]::UTF8) |
        ConvertFrom-Json
}

$manifest = Read-Json $ManifestPath
$conceptPath = [IO.Path]::GetFullPath((Join-Path $repoRoot ([string]$manifest.visualConcept.path)))
if (!(Test-Path -LiteralPath $conceptPath -PathType Leaf)) {
    throw "Approved Abyss concept is missing: $conceptPath"
}
$conceptHash = (Get-FileHash -LiteralPath $conceptPath -Algorithm SHA256).Hash
if ($conceptHash -cne [string]$manifest.visualConcept.sha256) {
    throw 'Approved Abyss concept hash does not match route.json.'
}

$tileSize = 24
$mapWidth = [int]$manifest.layout.mapWidth
$mapHeight = [int]$manifest.layout.mapHeight
$targetWidth = $mapWidth * $tileSize
$targetHeight = $mapHeight * $tileSize
$tileDirectory = Join-Path ([IO.Path]::GetFullPath($QuestRoot)) 'Content\Tile'
$tilePath = Join-Path $tileDirectory ($TileName + '.tile')
$indexPath = Join-Path $tileDirectory 'index.idx'
New-Item -ItemType Directory -Force -Path $tileDirectory | Out-Null

Add-Type -AssemblyName System.Drawing
$source = [Drawing.Bitmap]::new($conceptPath)
$canvas = [Drawing.Bitmap]::new($targetWidth, $targetHeight,
    [Drawing.Imaging.PixelFormat]::Format32bppArgb)
try {
    # Preserve the approved art's aspect ratio and fill the long GroundMap.
    # The concept's unused dark space on the right is the only cropped area.
    $scale = [Math]::Max($targetWidth / $source.Width, $targetHeight / $source.Height)
    $scaledWidth = [int][Math]::Ceiling($source.Width * $scale)
    $scaledHeight = [int][Math]::Ceiling($source.Height * $scale)
    $graphics = [Drawing.Graphics]::FromImage($canvas)
    try {
        $graphics.Clear([Drawing.Color]::Black)
        $graphics.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
        $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
        $graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
        $graphics.DrawImage($source, [Drawing.Rectangle]::new(0, 0, $scaledWidth, $scaledHeight),
            0, 0, $source.Width, $source.Height, [Drawing.GraphicsUnit]::Pixel)
    }
    finally { $graphics.Dispose() }

    $entries = New-Object System.Collections.Generic.List[object]
    $unique = New-Object System.Collections.Generic.List[byte[]]
    $byHash = @{}
    for ($x = 0; $x -lt $mapWidth; $x++) {
        for ($y = 0; $y -lt $mapHeight; $y++) {
            $tile = $canvas.Clone(
                [Drawing.Rectangle]::new($x * $tileSize, $y * $tileSize, $tileSize, $tileSize),
                [Drawing.Imaging.PixelFormat]::Format32bppArgb)
            try {
                $memory = [IO.MemoryStream]::new()
                try {
                    $tile.Save($memory, [Drawing.Imaging.ImageFormat]::Png)
                    $bytes = $memory.ToArray()
                }
                finally { $memory.Dispose() }
            }
            finally { $tile.Dispose() }

            $hasher = [Security.Cryptography.SHA256]::Create()
            try { $hashBytes = $hasher.ComputeHash($bytes) }
            finally { $hasher.Dispose() }
            $hash = [BitConverter]::ToString($hashBytes).Replace('-', '')
            if ($byHash.ContainsKey($hash)) {
                $record = [int]$byHash[$hash]
            }
            else {
                $record = $unique.Count
                $byHash[$hash] = $record
                $unique.Add($bytes)
            }
            $entries.Add([pscustomobject]@{ X = $x; Y = $y; Record = $record })
        }
    }

    $headerLength = 8L + (16L * $entries.Count)
    $positions = [long[]]::new($unique.Count)
    $cursor = $headerLength
    for ($index = 0; $index -lt $unique.Count; $index++) {
        $positions[$index] = $cursor
        $cursor += 8L + $unique[$index].LongLength
    }

    $stream = [IO.File]::Open($tilePath, [IO.FileMode]::Create,
        [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        $writer = [IO.BinaryWriter]::new($stream, [Text.Encoding]::UTF8, $true)
        try {
            $writer.Write([int]$tileSize)
            $writer.Write([int]$entries.Count)
            foreach ($entry in $entries) {
                $writer.Write([int]$entry.X)
                $writer.Write([int]$entry.Y)
                $writer.Write([long]$positions[[int]$entry.Record])
            }
            foreach ($bytes in $unique) {
                $writer.Write([long]$bytes.LongLength)
                $writer.Write($bytes)
            }
        }
        finally { $writer.Dispose() }
    }
    finally { $stream.Dispose() }
}
finally {
    $canvas.Dispose()
    $source.Dispose()
}

# Rebuild the quest-local tile guide so the engine can resolve the new sheet.
$nodes = New-Object System.Collections.Generic.List[object]
$tileFiles = @(Get-ChildItem -LiteralPath $tileDirectory -Filter '*.tile' -File |
    Sort-Object Name -CaseSensitive)
foreach ($file in $tileFiles) {
    $stream = $file.OpenRead()
    try {
        $reader = [IO.BinaryReader]::new($stream, [Text.Encoding]::UTF8, $true)
        try {
            $nodeTileSize = $reader.ReadInt32()
            $count = $reader.ReadInt32()
            $positions = New-Object System.Collections.Generic.List[object]
            for ($index = 0; $index -lt $count; $index++) {
                $positions.Add([pscustomobject]@{
                    X = $reader.ReadInt32(); Y = $reader.ReadInt32()
                    Position = $reader.ReadInt64()
                })
            }
            $nodes.Add([pscustomobject]@{
                Name = $file.BaseName; TileSize = $nodeTileSize; Positions = $positions
            })
        }
        finally { $reader.Dispose() }
    }
    finally { $stream.Dispose() }
}

$stream = [IO.File]::Open($indexPath, [IO.FileMode]::Create,
    [IO.FileAccess]::Write, [IO.FileShare]::None)
try {
    $writer = [IO.BinaryWriter]::new($stream, [Text.Encoding]::UTF8, $true)
    try {
        $writer.Write([int]$nodes.Count)
        foreach ($node in $nodes) {
            $writer.Write([string]$node.Name)
            $writer.Write([int]$node.TileSize)
            $writer.Write([int]$node.Positions.Count)
            foreach ($position in $node.Positions) {
                $writer.Write([int]$position.X)
                $writer.Write([int]$position.Y)
                $writer.Write([long]$position.Position)
            }
        }
    }
    finally { $writer.Dispose() }
}
finally { $stream.Dispose() }

[pscustomobject]@{
    Concept = $conceptPath
    ConceptSHA256 = $conceptHash
    Tile = $tilePath
    TileSHA256 = (Get-FileHash -LiteralPath $tilePath -Algorithm SHA256).Hash
    TileName = $TileName
    Dimensions = "${mapWidth}x${mapHeight}"
    Tiles = $mapWidth * $mapHeight
    UniqueTiles = $unique.Count
    Index = $indexPath
}
