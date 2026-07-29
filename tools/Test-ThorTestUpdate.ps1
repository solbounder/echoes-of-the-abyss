[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [string]$AndroidRoot = 'C:\programming_stuff\pmdo-android-player',
    [string]$QuestRoot
)

& (Join-Path $PSScriptRoot 'Test-EotaThorRelease.ps1') @PSBoundParameters

