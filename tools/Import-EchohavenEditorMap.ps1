[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$SourcePath = (Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'),
    [string]$BackupRoot = 'C:\src\pmd-eota\backups\echohaven-editor',
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$source = [IO.Path]::GetFullPath($SourcePath)
$runtimeGround = Join-Path $runtime `
    'MODS\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'
$validator = Join-Path $PSScriptRoot 'Test-EchohavenGroundStructure.ps1'
$groundProject = Join-Path $repoRoot `
    'tests\Eota.GroundImportSmoke\Eota.GroundImportSmoke.csproj'
$blockers = @()

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    $blockers += 'Close PMDC before importing the Echohaven Ground Editor map.'
}
foreach ($required in @($source, $runtimeGround, $validator, $groundProject, $DotNet)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        $blockers += "Missing required file: $required"
    }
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
$changed = $null -ne $sourceHash -and $null -ne $runtimeHash -and
    $sourceHash -cne $runtimeHash
$dirtySourceProtected = -not $sourceDirty
if ($sourceDirty) {
    $backupRootFull = [IO.Path]::GetFullPath($BackupRoot)
    if (Test-Path -LiteralPath $backupRootFull -PathType Container) {
        foreach ($directory in @(Get-ChildItem -LiteralPath $backupRootFull -Directory |
            Sort-Object LastWriteTimeUtc -Descending)) {
            $sessionSource = Join-Path $directory.FullName `
                'source-eota_echohaven.rsground'
            if (-not (Test-Path -LiteralPath $sessionSource -PathType Leaf)) {
                continue
            }
            $sessionSourceHash = (Get-FileHash -LiteralPath $sessionSource `
                -Algorithm SHA256).Hash
            if ($sessionSourceHash -ceq $sourceHash) {
                $dirtySourceProtected = $true
                break
            }
        }
    }
    if (-not $dirtySourceProtected) {
        $blockers += @"
The canonical Echohaven map is dirty and no editor-session backup matches its
current hash. Refusing to overwrite unrelated or untracked map work.
"@
    }
}

$plan = [pscustomobject]@{
    Source = $source
    RuntimeMap = $runtimeGround
    SourceSHA256 = $sourceHash
    RuntimeSHA256 = $runtimeHash
    Changed = $changed
    SourceDirty = $sourceDirty
    DirtySourceProtected = $dirtySourceProtected
    BackupRoot = [IO.Path]::GetFullPath($BackupRoot)
    Validator = $validator
    ReadyToImport = ($blockers.Count -eq 0)
    Blockers = @($blockers)
    DryRun = [bool]$DryRun
}
if ($DryRun) {
    return $plan
}
if ($blockers.Count -gt 0) {
    throw ($blockers -join [Environment]::NewLine)
}
if (-not $changed) {
    return [pscustomobject]@{
        Source = $source
        RuntimeMap = $runtimeGround
        SHA256 = $sourceHash
        Changed = $false
        Imported = $false
        Validation = 'not required; files already match'
    }
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$backupDirectory = Join-Path ([IO.Path]::GetFullPath($BackupRoot)) `
    ('import-' + $stamp)
New-Item -ItemType Directory -Force -Path $backupDirectory | Out-Null
Copy-Item -LiteralPath $source -Destination `
    (Join-Path $backupDirectory 'source-before.rsground')
Copy-Item -LiteralPath $runtimeGround -Destination `
    (Join-Path $backupDirectory 'runtime-editor-untouched.rsground')

$staged = Join-Path $backupDirectory 'runtime-staged-v10.rsground'
$prepareOutput = @(& $DotNet run --project $groundProject `
    --configuration Release -- --prepare-v10-editor-map $runtimeGround $staged 2>&1)
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $staged -PathType Leaf)) {
    throw "Echohaven V10 preparation failed:`n$($prepareOutput -join [Environment]::NewLine)"
}
$validation = & $validator -UpstreamRoot $UpstreamRoot -DotNet $DotNet `
    -GroundPath $staged
if (-not $validation.Passed) {
    throw 'Echohaven staged V10 validation did not return Passed=True.'
}
$stagedHash = (Get-FileHash -LiteralPath $staged -Algorithm SHA256).Hash

$temporary = $source + '.importing-' + [Guid]::NewGuid().ToString('N')
try {
    Copy-Item -LiteralPath $staged -Destination $temporary
    $temporaryHash = (Get-FileHash -LiteralPath $temporary -Algorithm SHA256).Hash
    if ($temporaryHash -cne $stagedHash) {
        throw 'The prepared V10 map changed while staging the import.'
    }
    Move-Item -LiteralPath $temporary -Destination $source -Force
} finally {
    Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue
}

$importedHash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
if ($importedHash -cne $stagedHash) {
    throw "Imported source hash '$importedHash' differs from staged V10 '$stagedHash'."
}

[pscustomobject]@{
    Source = $source
    RuntimeMap = $runtimeGround
    PreviousSHA256 = $sourceHash
    RuntimeSHA256 = $runtimeHash
    ImportedSHA256 = $importedHash
    BackupDirectory = $backupDirectory
    Preparation = $prepareOutput
    Changed = $true
    Imported = $true
    Validation = $validation
}
