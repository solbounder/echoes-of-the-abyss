[CmdletBinding()]
param(
    [string]$Source = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss'),
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [switch]$AllowEditorMapOverwrite
)

$ErrorActionPreference = 'Stop'
$sourceFull = [IO.Path]::GetFullPath($Source)
$modsRoot = [IO.Path]::GetFullPath((Join-Path $RuntimeRoot 'MODS'))
$destination = [IO.Path]::GetFullPath((Join-Path $modsRoot 'Echoes_of_the_Abyss'))
$safePrefix = $modsRoot.TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar

if (-not $destination.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to install outside '$modsRoot'."
}
if (-not (Test-Path -LiteralPath (Join-Path $sourceFull 'Mod.xml'))) {
    throw "Quest source not found at '$sourceFull'."
}
if (-not (Test-Path -LiteralPath (Join-Path $RuntimeRoot 'PMDC.exe'))) {
    throw "PMDC runtime not found at '$RuntimeRoot'."
}

$protectedEditorMaps = @(
    [pscustomobject]@{
        Label = 'Echohaven'
        RelativePath = 'Data\Ground\eota_echohaven.rsground'
        ImportTool = 'tools\Import-EchohavenEditorMap.ps1'
    },
    [pscustomobject]@{
        Label = 'Intro Clearing'
        RelativePath = 'Data\Ground\eota_intro_clearing.rsground'
        ImportTool = 'tools\Import-IntroClearingEditorMap.ps1'
    }
)
foreach ($protected in $protectedEditorMaps) {
    $sourceGround = Join-Path $sourceFull $protected.RelativePath
    $runtimeGround = Join-Path $destination $protected.RelativePath
    if (-not (Test-Path -LiteralPath $sourceGround -PathType Leaf) -or
        -not (Test-Path -LiteralPath $runtimeGround -PathType Leaf)) {
        continue
    }
    $sourceGroundHash = (Get-FileHash -LiteralPath $sourceGround -Algorithm SHA256).Hash
    $runtimeGroundHash = (Get-FileHash -LiteralPath $runtimeGround -Algorithm SHA256).Hash
    if ($sourceGroundHash -cne $runtimeGroundHash -and -not $AllowEditorMapOverwrite) {
        throw @"
The runtime $($protected.Label) map differs from the canonical source map. This
usually means Ground Editor work has not been imported. Refusing to erase it.
Runtime: $runtimeGround
Source:  $sourceGround
Run $($protected.ImportTool) after closing PMDC, or pass
-AllowEditorMapOverwrite only when intentionally discarding the runtime map.
"@
    }
}

New-Item -ItemType Directory -Force -Path $modsRoot | Out-Null
if (Test-Path -LiteralPath $destination) {
    Remove-Item -LiteralPath $destination -Recurse -Force
}
Copy-Item -LiteralPath $sourceFull -Destination $destination -Recurse -Force

[pscustomobject]@{
    Source = $sourceFull
    Destination = $destination
    Manifest = (Join-Path $destination 'Mod.xml')
}
