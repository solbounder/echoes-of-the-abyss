[CmdletBinding()]
param(
    [string]$AndroidRoot = 'C:\programming_stuff\pmdo-android-player',
    [string]$QuestRoot,
    [string]$Destination = 'C:\programming_stuff\Echoes-of-the-Abyss-Android-Thor-Update-v0.8.6.zip',
    [switch]$Force
)

& (Join-Path $PSScriptRoot 'New-EotaThorRelease.ps1') @PSBoundParameters

