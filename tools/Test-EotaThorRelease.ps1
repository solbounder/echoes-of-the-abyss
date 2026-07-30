[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [string]$AndroidRoot = 'C:\programming_stuff\pmdo-android-player',
    [string]$QuestRoot
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
if ([string]::IsNullOrWhiteSpace($QuestRoot)) {
    $QuestRoot = Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss'
}
$packagePath = (Resolve-Path -LiteralPath $Package).Path
$android = (Resolve-Path -LiteralPath $AndroidRoot).Path
$quest = (Resolve-Path -LiteralPath $QuestRoot).Path
$apkSource = Join-Path $android `
    'src\PMDO.Android\bin\Release\net10.0-android\android-arm64\io.github.solbounder.pmdoandroid-Signed.apk'
$apkName = 'PMDO-Android-Player-v0.1.12.apk'
[xml]$project = [IO.File]::ReadAllText((Join-Path $android 'src\PMDO.Android\PMDO.Android.csproj'))
[xml]$mod = [IO.File]::ReadAllText((Join-Path $quest 'Mod.xml'))
if ([string]$project.Project.PropertyGroup.ApplicationDisplayVersion -cne '0.1.12' -or
    [string]$project.Project.PropertyGroup.ApplicationVersion -cne '13' -or
    [string]$mod.Header.Version -cne '0.8.7') {
    throw 'Thor release sources do not match Android 0.1.12/13 and Quest 0.8.7.'
}
$source = @{}
foreach ($file in @(Get-ChildItem -LiteralPath $quest -Recurse -File)) {
    $relative = $file.FullName.Substring($quest.Length + 1).Replace('\', '/')
    $source['Echoes_of_the_Abyss/' + $relative] = $file
}
$expectedCount = $source.Count + 2
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) (
    'eota-thor-release-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($tempRoot) | Out-Null
try {
    $stream = [IO.File]::OpenRead($packagePath)
    $archive = [IO.Compression.ZipArchive]::new(
        $stream, [IO.Compression.ZipArchiveMode]::Read, $false)
    try {
        $names = @($archive.Entries.FullName)
        if ($names.Count -ne $expectedCount -or
            @($names | Group-Object -CaseSensitive |
                Where-Object Count -gt 1).Count -gt 0 -or
            $names -cnotcontains $apkName -or
            $names -cnotcontains 'ANDROID-THOR-RELEASE.txt') {
            throw 'Thor release has an unexpected file set.'
        }
        foreach ($entry in $archive.Entries) {
            if ($entry.FullName.StartsWith('/') -or
                $entry.FullName -match '(^|/)\.\.(/|$)' -or
                $entry.LastWriteTime.DateTime -ne
                    [datetime]::new(1980, 1, 1, 0, 0, 0)) {
                throw "Unsafe Thor update entry: $($entry.FullName)"
            }
            if ($entry.FullName.StartsWith(
                    'Echoes_of_the_Abyss/',
                    [StringComparison]::Ordinal)) {
                if (-not $source.ContainsKey($entry.FullName)) {
                    throw "Unexpected Quest entry: $($entry.FullName)"
                }
                $entryStream = $entry.Open()
                $sha = [Security.Cryptography.SHA256]::Create()
                try {
                    $actual = [BitConverter]::ToString(
                        $sha.ComputeHash($entryStream)).Replace('-', '')
                } finally {
                    $sha.Dispose()
                    $entryStream.Dispose()
                }
                $file = $source[$entry.FullName]
                if ($entry.Length -ne $file.Length -or
                    $actual -cne (Get-FileHash -LiteralPath $file.FullName `
                        -Algorithm SHA256).Hash) {
                    throw "Quest entry differs from source: $($entry.FullName)"
                }
            }
        }
        $apkPath = Join-Path $tempRoot $apkName
        $apkInput = $archive.GetEntry($apkName).Open()
        $apkOutput = [IO.File]::Create($apkPath)
        try {
            $apkInput.CopyTo($apkOutput)
        } finally {
            $apkInput.Dispose()
            $apkOutput.Dispose()
        }
        if ((Get-FileHash $apkPath -Algorithm SHA256).Hash -cne
            (Get-FileHash $apkSource -Algorithm SHA256).Hash) {
            throw 'Packaged APK differs from the audited source APK.'
        }
        $guideStream = $archive.GetEntry('ANDROID-THOR-RELEASE.txt').Open()
        $reader = [IO.StreamReader]::new(
            $guideStream, [Text.Encoding]::UTF8, $true)
        try {
            $guide = $reader.ReadToEnd()
        } finally {
            $reader.Dispose()
            $guideStream.Dispose()
        }
        if (-not $guide.Contains('Android player: 0.1.12') -or
            -not $guide.Contains('Quest:           0.8.7') -or
            -not $guide.Contains('EOTA runtime:    contract 3') -or
            -not $guide.Contains(
                (Get-FileHash $apkPath -Algorithm SHA256).Hash)) {
            throw 'Thor release guide does not identify the final payload.'
        }
    } finally {
        $archive.Dispose()
        $stream.Dispose()
    }
    & (Join-Path $android 'tools\Test-Apk.ps1') -Apk $apkPath
    if ($LASTEXITCODE -ne 0) {
        throw 'Packaged Android APK audit failed.'
    }
} finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}

[pscustomobject]@{
    Package = $packagePath
    Entries = $expectedCount
    SHA256 = (Get-FileHash $packagePath -Algorithm SHA256).Hash
    AndroidVersion = '0.1.12'
    QuestVersion = '0.8.7'
    RuntimeContract = 3
    Passed = $true
}
