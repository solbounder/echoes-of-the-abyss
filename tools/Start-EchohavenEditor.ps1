[CmdletBinding()]
param(
    [ValidateSet('de', 'en')]
    [string]$Language = 'de',
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$SourcePath = (Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'),
    [string]$BackupRoot = 'C:\src\pmd-eota\backups\echohaven-editor',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$source = [IO.Path]::GetFullPath($SourcePath)
$runtimeGround = Join-Path $runtime `
    'MODS\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'
$executable = Join-Path $runtime 'PMDC.exe'
$installer = Join-Path $PSScriptRoot 'Install-Quest.ps1'
$blockers = @()

foreach ($required in @($source, $runtimeGround, $executable, $installer)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        $blockers += "Missing required file: $required"
    }
}
if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    $blockers += 'Close PMDC before starting the Echohaven Ground Editor.'
}

$sourceDirty = $false
$repoFull = [IO.Path]::GetFullPath($repoRoot).TrimEnd(
    [IO.Path]::DirectorySeparatorChar,
    [IO.Path]::AltDirectorySeparatorChar)
$repoPrefix = $repoFull + [IO.Path]::DirectorySeparatorChar
if ($source.StartsWith($repoPrefix, [StringComparison]::OrdinalIgnoreCase)) {
    $relativeSource = $source.Substring($repoPrefix.Length).Replace('\', '/')
    $status = @(& git -C $repoFull status --porcelain -- $relativeSource 2>&1)
    if ($LASTEXITCODE -ne 0) {
        $blockers += "Unable to inspect Git state for '$source'."
    } elseif ($status.Count -gt 0) {
        $sourceDirty = $true
    }
}

$sourceHash = $null
$runtimeHash = $null
if (Test-Path -LiteralPath $source -PathType Leaf) {
    $sourceHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
}
if (Test-Path -LiteralPath $runtimeGround -PathType Leaf) {
    $runtimeHash = (Get-FileHash -LiteralPath $runtimeGround -Algorithm SHA256).Hash
}
$pendingImport = $null -ne $sourceHash -and $null -ne $runtimeHash -and
    $sourceHash -cne $runtimeHash
$installRequired = -not $pendingImport

$plan = [pscustomobject]@{
    Source = $source
    RuntimeMap = $runtimeGround
    SourceSHA256 = $sourceHash
    RuntimeSHA256 = $runtimeHash
    PendingImport = $pendingImport
    InstallRequired = $installRequired
    SourceDirty = $sourceDirty
    BackupRoot = [IO.Path]::GetFullPath($BackupRoot)
    Executable = $executable
    LaunchArguments = "-dev -lang $Language -quest Echoes_of_the_Abyss"
    ReadyToLaunch = ($blockers.Count -eq 0)
    Blockers = @($blockers)
    DryRun = [bool]$DryRun
}
if ($DryRun) {
    return $plan
}
if ($blockers.Count -gt 0) {
    throw ($blockers -join [Environment]::NewLine)
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$backupDirectory = Join-Path ([IO.Path]::GetFullPath($BackupRoot)) $stamp
New-Item -ItemType Directory -Force -Path $backupDirectory | Out-Null
Copy-Item -LiteralPath $source -Destination `
    (Join-Path $backupDirectory 'source-eota_echohaven.rsground')
Copy-Item -LiteralPath $runtimeGround -Destination `
    (Join-Path $backupDirectory 'runtime-eota_echohaven.rsground')

if ($installRequired) {
    & $installer -RuntimeRoot $runtime | Out-Null
}

$info = New-Object Diagnostics.ProcessStartInfo
$info.FileName = $executable
$info.Arguments = $plan.LaunchArguments
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $false
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Normal
$process = [Diagnostics.Process]::Start($info)
$process.WaitForExit()

if (-not (Test-Path -LiteralPath $runtimeGround -PathType Leaf)) {
    throw "PMDC closed without the runtime map at '$runtimeGround'."
}
$runtimeHashAfter = (Get-FileHash -LiteralPath $runtimeGround -Algorithm SHA256).Hash
$pendingAfter = $runtimeHashAfter -cne $sourceHash
if ($process.ExitCode -ne 0) {
    throw "PMDC exited with code $($process.ExitCode). Backup: '$backupDirectory'."
}

[pscustomobject]@{
    Source = $source
    RuntimeMap = $runtimeGround
    SourceSHA256 = $sourceHash
    RuntimeSHA256Before = $runtimeHash
    RuntimeSHA256After = $runtimeHashAfter
    BackupDirectory = $backupDirectory
    ResumedPendingImport = $pendingImport
    PendingImport = $pendingAfter
    NextCommand = if ($pendingAfter) {
        '.\tools\Import-EchohavenEditorMap.ps1'
    } else { $null }
    ExitCode = $process.ExitCode
}
