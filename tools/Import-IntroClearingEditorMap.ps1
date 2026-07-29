[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$SourcePath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss\Data\Ground\eota_intro_clearing.rsground'),
    [string]$BackupRoot = 'C:\src\pmd-eota\backups\intro-clearing-editor',
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot); $source = [IO.Path]::GetFullPath($SourcePath)
$runtimeMap = Join-Path $runtime 'MODS\Echoes_of_the_Abyss\Data\Ground\eota_intro_clearing.rsground'; $validator = Join-Path $PSScriptRoot 'Test-IntroClearingGroundStructure.ps1'
foreach ($path in @($source, $runtimeMap, $validator)) { if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing required file: $path" } }
if (Get-Process PMDC -ErrorAction SilentlyContinue) { throw 'Close PMDC before importing the Intro Clearing Ground Editor map.' }
$sourceHash = (Get-FileHash $source -Algorithm SHA256).Hash; $runtimeHash = (Get-FileHash $runtimeMap -Algorithm SHA256).Hash
$plan = [pscustomobject]@{ Source = $source; RuntimeMap = $runtimeMap; SourceSHA256 = $sourceHash; RuntimeSHA256 = $runtimeHash; Changed = $sourceHash -cne $runtimeHash; BackupRoot = [IO.Path]::GetFullPath($BackupRoot); DryRun = [bool]$DryRun }
if ($DryRun) { return $plan }; if (-not $plan.Changed) { return $plan }
$backup = Join-Path $plan.BackupRoot ('import-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff')); New-Item -ItemType Directory -Force -Path $backup | Out-Null
Copy-Item $source (Join-Path $backup 'source-before.rsground'); Copy-Item $runtimeMap (Join-Path $backup 'runtime-editor-untouched.rsground')
& $validator -GroundPath $runtimeMap | Out-Null
$temporary = $source + '.importing-' + [Guid]::NewGuid().ToString('N')
try { Copy-Item $runtimeMap $temporary; Move-Item $temporary $source -Force } finally { Remove-Item $temporary -Force -ErrorAction SilentlyContinue }
& $validator -GroundPath $source | Out-Null
[pscustomobject]@{ Source = $source; RuntimeMap = $runtimeMap; BackupDirectory = $backup; Imported = $true; Passed = $true }
