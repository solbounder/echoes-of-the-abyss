[CmdletBinding()]
param(
    [string]$Root = 'C:\src\pmd-eota'
)

$ErrorActionPreference = 'Stop'
$version = '8.0.422'
$archiveUri = "https://builds.dotnet.microsoft.com/dotnet/Sdk/$version/dotnet-sdk-$version-win-x64.zip"
$expectedArchiveSha512 = '6F5667AB09BF62A0F6A459035E1F67149DE162F645D3846ADBDEB877A26E1FDC892C54AE3ED17072280F67B29C1DA6F1910C234831300F7125539DCFA2758966'
$installDir = Join-Path $Root '.dotnet'
$artifactDir = Join-Path $Root 'artifacts'
$archive = Join-Path $artifactDir "dotnet-sdk-$version-win-x64.zip"

New-Item -ItemType Directory -Force -Path $artifactDir | Out-Null

if (Test-Path -LiteralPath (Join-Path $installDir 'dotnet.exe') -PathType Leaf) {
    $installedVersion = (& (Join-Path $installDir 'dotnet.exe') --version).Trim()
    if ($installedVersion -cne $version) { throw "Install directory contains .NET SDK $installedVersion instead of $version." }
} else {
    if ((Test-Path -LiteralPath $installDir) -and @(Get-ChildItem -LiteralPath $installDir -Force).Count -gt 0) {
        throw "SDK install directory must be empty: $installDir"
    }
    if (-not (Test-Path -LiteralPath $archive -PathType Leaf)) {
        Invoke-WebRequest -UseBasicParsing -Uri $archiveUri -OutFile $archive
    }
    $actualArchiveHash = (Get-FileHash -Algorithm SHA512 -LiteralPath $archive).Hash
    if ($actualArchiveHash -cne $expectedArchiveSha512) {
        throw 'Downloaded SDK archive does not match the pinned official SHA-512 digest.'
    }
    New-Item -ItemType Directory -Force -Path $installDir | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($archive, $installDir)
}

$dotnet = Join-Path $installDir 'dotnet.exe'
$actualVersion = (& $dotnet --version).Trim()
if ($actualVersion -ne $version) {
    throw "Expected SDK $version, got $actualVersion."
}

if ((Test-Path -LiteralPath $archive -PathType Leaf) -and
    (Get-FileHash -Algorithm SHA512 -LiteralPath $archive).Hash -cne $expectedArchiveSha512) {
    throw 'Cached SDK archive does not match the pinned official SHA-512 digest.'
}

[pscustomobject]@{
    DotNet = $dotnet
    Version = $actualVersion
    Archive = $archive
    ArchiveVerified = (Test-Path -LiteralPath $archive -PathType Leaf)
}
