[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$sourceRoot = Join-Path $repoRoot 'assets\source\ui'
$contentRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Content\Icon'
$sourcePath = Join-Path $sourceRoot 'EOTA_Mission_Letter.png'
$compiledPath = Join-Path $contentRoot 'EOTA_Mission_Letter.dir'

[IO.Directory]::CreateDirectory($sourceRoot) | Out-Null
[IO.Directory]::CreateDirectory($contentRoot) | Out-Null
Add-Type -AssemblyName System.Drawing

$bitmap = [Drawing.Bitmap]::new(12, 12,
    [Drawing.Imaging.PixelFormat]::Format32bppArgb)
try {
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.Clear([Drawing.Color]::Transparent)
        $graphics.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::None
        $graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half

        $outline = [Drawing.Color]::FromArgb(255, 91, 57, 0)
        $shadow = [Drawing.Color]::FromArgb(255, 218, 151, 20)
        $paper = [Drawing.Color]::FromArgb(255, 255, 220, 68)
        $shine = [Drawing.Color]::FromArgb(255, 255, 243, 137)
        $outlinePen = [Drawing.Pen]::new($outline, 1)
        $shadowBrush = [Drawing.SolidBrush]::new($shadow)
        $paperBrush = [Drawing.SolidBrush]::new($paper)
        $shineBrush = [Drawing.SolidBrush]::new($shine)
        try {
            $graphics.FillRectangle($shadowBrush, 1, 3, 10, 7)
            $graphics.FillRectangle($paperBrush, 1, 2, 10, 7)
            $graphics.DrawRectangle($outlinePen, 1, 2, 9, 7)
            $graphics.FillPolygon($shineBrush, [Drawing.Point[]]@(
                [Drawing.Point]::new(2, 3),
                [Drawing.Point]::new(9, 3),
                [Drawing.Point]::new(5, 6)))
            $graphics.DrawLine($outlinePen, 2, 3, 5, 6)
            $graphics.DrawLine($outlinePen, 9, 3, 5, 6)
            $graphics.DrawLine($outlinePen, 2, 8, 4, 6)
            $graphics.DrawLine($outlinePen, 9, 8, 7, 6)
        }
        finally {
            $outlinePen.Dispose()
            $shadowBrush.Dispose()
            $paperBrush.Dispose()
            $shineBrush.Dispose()
        }
    }
    finally {
        $graphics.Dispose()
    }

    $png = [IO.MemoryStream]::new()
    try {
        $bitmap.Save($png, [Drawing.Imaging.ImageFormat]::Png)
        [IO.File]::WriteAllBytes($sourcePath, $png.ToArray())

        $stream = [IO.File]::Open($compiledPath, [IO.FileMode]::Create,
            [IO.FileAccess]::Write, [IO.FileShare]::None)
        $writer = [IO.BinaryWriter]::new($stream)
        try {
            $bytes = $png.ToArray()
            $writer.Write([Int64]$bytes.Length)
            $writer.Write($bytes)
            $writer.Write([Int32]12)
            $writer.Write([Int32]12)
            $writer.Write([Int32]0)
            $writer.Write([Int32]1)
        }
        finally {
            $writer.Dispose()
        }
    }
    finally {
        $png.Dispose()
    }
}
finally {
    $bitmap.Dispose()
}

[pscustomobject]@{
    Source = $sourcePath
    Compiled = $compiledPath
    Width = 12
    Height = 12
}
