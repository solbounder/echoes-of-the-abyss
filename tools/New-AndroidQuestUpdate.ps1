[CmdletBinding()]
param(
    [string]$QuestRoot,
    [string]$Destination,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($QuestRoot)) {
    $QuestRoot = Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss'
}
Add-Type -AssemblyName System.IO.Compression
$quest = (Resolve-Path -LiteralPath $QuestRoot).Path
[xml]$mod = [IO.File]::ReadAllText((Join-Path $quest 'Mod.xml'), [Text.Encoding]::UTF8)
$version = [string]$mod.Header.Version
if ([string]$mod.Header.Namespace -cne 'echoes_of_the_abyss' -or
    [string]$mod.Header.ModType -cne 'Quest' -or
    [string]$mod.Header.GameVersion -cne '0.8.12.0' -or
    $version -cne '0.8.7') { throw 'Quest identity/version does not match the Android update contract.' }
if (!$Destination) {
    $packageRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $Destination = Join-Path $packageRoot "Echoes-of-the-Abyss-Android-Quest-Update-v$version.zip"
}

$allowedTopLevel = @('Content', 'Data', 'Licenses', 'Strings', 'ATTRIBUTION.md', 'Mod.xml')
$allowedExtensions = @(
    '.chara', '.dir', '.idx', '.json', '.lua', '.md', '.ogg', '.png',
    '.resx', '.rsground', '.rsmap', '.tile', '.txt', '.xml')
$forbiddenSegments = @('.git', '.vs', 'artifacts', 'bin', 'obj', 'output', 'SAVE', 'REPLAY', 'RESCUE', 'LOG', 'SCREENSHOT', 'Screenshots')
$files = @(Get-ChildItem -LiteralPath $quest -Recurse -File | Sort-Object { $_.FullName.Substring($quest.Length + 1).Replace('\', '/') } -CaseSensitive)
if ($files.Count -lt 400) { throw "Quest update is unexpectedly incomplete ($($files.Count) files)." }
foreach ($file in $files) {
    $relative = $file.FullName.Substring($quest.Length + 1).Replace('\', '/')
    $parts = @($relative -split '/')
    if ($allowedTopLevel -cnotcontains $parts[0] -or
        @($parts | Where-Object { $forbiddenSegments -ccontains $_ }).Count -gt 0 -or
        $file.Name.StartsWith('.', [StringComparison]::Ordinal) -or
        $allowedExtensions -cnotcontains $file.Extension.ToLowerInvariant() -or
        $file.Length -gt 64MB) { throw "Unsafe Android Quest file: $relative" }
}

$destinationPath = [IO.Path]::GetFullPath($Destination)
if (Test-Path -LiteralPath $destinationPath) {
    if (!$Force) { throw "Destination already exists: $destinationPath (use -Force to replace it)" }
    Remove-Item -LiteralPath $destinationPath -Force
}
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destinationPath) | Out-Null
$stream = [IO.File]::Open($destinationPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
try {
    $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create, $false)
    try {
        foreach ($file in $files) {
            $relative = $file.FullName.Substring($quest.Length + 1).Replace('\', '/')
            $entry = $archive.CreateEntry('Echoes_of_the_Abyss/' + $relative, [IO.Compression.CompressionLevel]::Optimal)
            $entry.LastWriteTime = [DateTimeOffset]::new(1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
            $output = $entry.Open()
            $input = $file.OpenRead()
            try { $input.CopyTo($output) } finally { $input.Dispose(); $output.Dispose() }
        }
    } finally { $archive.Dispose() }
} finally { $stream.Dispose() }

[pscustomobject]@{
    Destination = $destinationPath
    QuestVersion = $version
    Files = $files.Count
    Bytes = (Get-Item -LiteralPath $destinationPath).Length
    SHA256 = (Get-FileHash -LiteralPath $destinationPath -Algorithm SHA256).Hash
    ContainsApk = $false
    ContainsSaves = $false
}
