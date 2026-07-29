[CmdletBinding()]
param(
    [ValidateSet('de', 'en')][string]$Language = 'de',
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$SourcePath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'quest\Echoes_of_the_Abyss\Data\Ground\eota_intro_clearing.rsground'),
    [string]$BackupRoot = 'C:\src\pmd-eota\backups\intro-clearing-editor',
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot); $source = [IO.Path]::GetFullPath($SourcePath)
$runtimeMap = Join-Path $runtime 'MODS\Echoes_of_the_Abyss\Data\Ground\eota_intro_clearing.rsground'; $exe = Join-Path $runtime 'PMDC.exe'
$missing = @($source, $runtimeMap, $exe) | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) }
if ($missing.Count -gt 0) { throw ('Missing required file: ' + ($missing -join ', ')) }
if (Get-Process PMDC -ErrorAction SilentlyContinue) { throw 'Close PMDC before starting the Intro Clearing Ground Editor.' }
$sourceHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash; $runtimeHash = (Get-FileHash -LiteralPath $runtimeMap -Algorithm SHA256).Hash
$plan = [pscustomobject]@{ Source = $source; RuntimeMap = $runtimeMap; SourceSHA256 = $sourceHash; RuntimeSHA256 = $runtimeHash; PendingImport = $sourceHash -cne $runtimeHash; BackupRoot = [IO.Path]::GetFullPath($BackupRoot); DryRun = [bool]$DryRun }
if ($DryRun) { return $plan }
$backup = Join-Path $plan.BackupRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff'); New-Item -ItemType Directory -Force -Path $backup | Out-Null
Copy-Item -LiteralPath $source -Destination (Join-Path $backup 'source-eota_intro_clearing.rsground'); Copy-Item -LiteralPath $runtimeMap -Destination (Join-Path $backup 'runtime-eota_intro_clearing.rsground')
$info = [Diagnostics.ProcessStartInfo]::new($exe, "-dev -lang $Language -quest Echoes_of_the_Abyss"); $info.WorkingDirectory = $runtime; $info.UseShellExecute = $false; $info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Normal
$process = [Diagnostics.Process]::Start($info); $process.WaitForExit()
if ($process.ExitCode -ne 0) { throw "PMDC exited with code $($process.ExitCode). Backup: '$backup'." }
[pscustomobject]@{
    Source = $source
    RuntimeMap = $runtimeMap
    BackupDirectory = $backup
    ResumedPendingImport = $plan.PendingImport
    PendingImport = ((Get-FileHash $source -Algorithm SHA256).Hash -cne (Get-FileHash $runtimeMap -Algorithm SHA256).Hash)
    NextCommand = '.\tools\Import-IntroClearingEditorMap.ps1'
}
