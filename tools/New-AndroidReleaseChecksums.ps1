[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$ReleaseDirectory
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$releaseRoot = [IO.Path]::GetFullPath($ReleaseDirectory)
[xml]$mod = Get-Content -LiteralPath (
    Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Mod.xml') -Raw
$version = [string]$mod.Header.Version
$names = @(
    "Echoes-of-the-Abyss-Android-Quest-Update-v$version.zip",
    "Echoes-of-the-Abyss-Android-Thor-Update-v$version.zip"
)
$lines = foreach ($name in $names) {
    $path = Join-Path $releaseRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Android release package is missing: $path"
    }
    "$((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant())  $name"
}
$path = Join-Path $releaseRoot 'SHA256SUMS.txt'
[IO.File]::WriteAllText(
    $path, (($lines -join "`n") + "`n"), [Text.UTF8Encoding]::new($false))
[pscustomobject]@{
    Version = $version
    Checksums = $path
    Packages = $names.Count
}
