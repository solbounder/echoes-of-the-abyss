[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64'
)

$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $RuntimeRoot

$executable = Join-Path $RuntimeRoot 'PMDC.exe'
Push-Location $RuntimeRoot
try {
    & $executable -dev -quest Echoes_of_the_Abyss
} finally {
    Pop-Location
}
