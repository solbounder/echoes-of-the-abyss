[CmdletBinding()]
param(
    [string]$AndroidRoot = 'C:\programming_stuff\pmdo-android-player',
    [string]$QuestRoot,
    [string]$Destination =
    'C:\programming_stuff\Echoes-of-the-Abyss-Android-Thor-Update-v0.8.7.zip',
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
if ([string]::IsNullOrWhiteSpace($QuestRoot)) {
    $QuestRoot = Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss'
}
$android = (Resolve-Path -LiteralPath $AndroidRoot).Path
$quest = (Resolve-Path -LiteralPath $QuestRoot).Path
$projectPath = Join-Path $android 'src\PMDO.Android\PMDO.Android.csproj'
$apkPath = Join-Path $android `
    'src\PMDO.Android\bin\Release\net10.0-android\android-arm64\io.github.solbounder.pmdoandroid-Signed.apk'
$runtimeGame = Join-Path $android `
    '.cache\upstream\PMDODump\PMDC\RogueEssence\RogueEssence\Lua\ScriptGame.cs'

[xml]$project = [IO.File]::ReadAllText($projectPath)
[xml]$mod = [IO.File]::ReadAllText((Join-Path $quest 'Mod.xml'))
$androidVersion = [string]$project.Project.PropertyGroup.ApplicationDisplayVersion
$versionCode = [string]$project.Project.PropertyGroup.ApplicationVersion
$questVersion = [string]$mod.Header.Version
if ($androidVersion -cne '0.1.12' -or $versionCode -cne '13' -or
    $questVersion -cne '0.8.7') {
    throw "Release must use Android 0.1.12/13 and Quest 0.8.7."
}
if (-not (Test-Path -LiteralPath $apkPath) -or
    ([IO.File]::ReadAllText($runtimeGame)).IndexOf(
        'return 3;', [StringComparison]::Ordinal) -lt 0) {
    throw 'Signed Contract-3 Android APK/runtime is unavailable.'
}

$allowedTopLevel = @(
    'Content', 'Data', 'Licenses', 'Strings', 'ATTRIBUTION.md', 'Mod.xml')
$forbiddenSegments = @(
    '.git', '.vs', 'artifacts', 'bin', 'obj', 'output', 'SAVE', 'REPLAY',
    'RESCUE', 'LOG', 'SCREENSHOT', 'Screenshots')
$files = @(Get-ChildItem -LiteralPath $quest -Recurse -File |
    Sort-Object {
        $_.FullName.Substring($quest.Length + 1).Replace('\', '/')
    } -CaseSensitive)
if ($files.Count -lt 400) {
    throw "Quest update is unexpectedly incomplete ($($files.Count) files)."
}
foreach ($file in $files) {
    $relative = $file.FullName.Substring($quest.Length + 1).Replace('\', '/')
    $parts = @($relative -split '/')
    if ($allowedTopLevel -cnotcontains $parts[0] -or
        @($parts | Where-Object {
            $forbiddenSegments -ccontains $_
        }).Count -gt 0 -or
        $file.Name.StartsWith('.', [StringComparison]::Ordinal) -or
        $file.Length -gt 64MB) {
        throw "Unsafe Thor Quest file: $relative"
    }
}

$apkHash = (Get-FileHash -LiteralPath $apkPath -Algorithm SHA256).Hash
$questLines = foreach ($file in $files) {
    $relative = $file.FullName.Substring($quest.Length + 1).Replace('\', '/')
    "$relative`t$((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash)"
}
$utf8 = [Text.UTF8Encoding]::new($false)
$questDigestBytes = $utf8.GetBytes(($questLines -join "`n"))
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $questHash = [BitConverter]::ToString(
        $sha.ComputeHash($questDigestBytes)).Replace('-', '')
} finally {
    $sha.Dispose()
}
$guide = @"
ECHOES OF THE ABYSS - ANDROID THOR RELEASE
===========================================

This final combined release contains:

  Android player: 0.1.12 (versionCode 13)
  Quest:           0.8.7
  EOTA runtime:    contract 3

It contains the signed Android APK and the complete updated Quest tree with
Xatu's rarity-first Resonance Call, visible odds, stacked guarantees,
Epic/Mythic hard pity, and rarity-scaled reveal presentation. It also retains
the DX-style Rainbow/DX Gummi and Special Skill system and prior playtest fixes.

1. Extract this ZIP on the Thor.
2. Install PMDO-Android-Player-v0.1.12.apk over the existing app.
   Do not uninstall the app.
3. In the launcher import the Echoes_of_the_Abyss folder or ZIP content as
   the Quest replacement.
4. Start the installed Quest and continue the existing save.

APK SHA-256:
$apkHash

Quest tree SHA-256:
$questHash
"@
$guideBytes = $utf8.GetBytes($guide.Replace("`r`n", "`n"))

$destinationPath = [IO.Path]::GetFullPath($Destination)
[IO.Directory]::CreateDirectory((Split-Path -Parent $destinationPath)) |
    Out-Null
if (Test-Path -LiteralPath $destinationPath) {
    if (-not $Force) {
        throw "Destination already exists: $destinationPath (use -Force)"
    }
    Remove-Item -LiteralPath $destinationPath -Force
}

$output = [IO.File]::Open(
    $destinationPath, [IO.FileMode]::CreateNew,
    [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
try {
    $archive = [IO.Compression.ZipArchive]::new(
        $output, [IO.Compression.ZipArchiveMode]::Create, $false)
    try {
        foreach ($file in $files) {
            $relative =
                $file.FullName.Substring($quest.Length + 1).Replace('\', '/')
            $entry = $archive.CreateEntry(
                'Echoes_of_the_Abyss/' + $relative,
                [IO.Compression.CompressionLevel]::Optimal)
            $entry.LastWriteTime = [DateTimeOffset]::new(
                1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
            $entryStream = $entry.Open()
            $input = $file.OpenRead()
            try {
                $input.CopyTo($entryStream)
            } finally {
                $input.Dispose()
                $entryStream.Dispose()
            }
        }
        $apkEntry = $archive.CreateEntry(
            "PMDO-Android-Player-v$androidVersion.apk",
            [IO.Compression.CompressionLevel]::Optimal)
        $apkEntry.LastWriteTime = [DateTimeOffset]::new(
            1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
        $apkOutput = $apkEntry.Open()
        $apkInput = [IO.File]::OpenRead($apkPath)
        try {
            $apkInput.CopyTo($apkOutput)
        } finally {
            $apkInput.Dispose()
            $apkOutput.Dispose()
        }
        $guideEntry = $archive.CreateEntry(
            'ANDROID-THOR-RELEASE.txt', [IO.Compression.CompressionLevel]::Optimal)
        $guideEntry.LastWriteTime = [DateTimeOffset]::new(
            1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
        $guideOutput = $guideEntry.Open()
        try {
            $guideOutput.Write($guideBytes, 0, $guideBytes.Length)
        } finally {
            $guideOutput.Dispose()
        }
    } finally {
        $archive.Dispose()
    }
} finally {
    $output.Dispose()
}

[pscustomobject]@{
    Destination = $destinationPath
    AndroidVersion = $androidVersion
    QuestVersion = $questVersion
    RuntimeContract = 3
    Entries = $files.Count + 2
    Bytes = (Get-Item -LiteralPath $destinationPath).Length
    ApkSHA256 = $apkHash
    QuestSHA256 = $questHash
    ZipSHA256 =
        (Get-FileHash -LiteralPath $destinationPath -Algorithm SHA256).Hash
}
