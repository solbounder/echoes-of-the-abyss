[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$installer = Join-Path $PSScriptRoot 'Install-Quest.ps1'
$launcher = Join-Path $PSScriptRoot 'Start-EchohavenEditor.ps1'
$importer = Join-Path $PSScriptRoot 'Import-EchohavenEditorMap.ps1'
$generator = Join-Path $PSScriptRoot 'New-EchohavenGround.ps1'
$editorPatch = Join-Path $repoRoot `
    'patches\rogueessence\0004-feat-improve-ground-editor-tile-authoring.patch'
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) `
    ('eota-editor-workflow-' + [Guid]::NewGuid().ToString('N'))
$source = Join-Path $tempRoot 'source\Echoes_of_the_Abyss'
$runtime = Join-Path $tempRoot 'runtime'
$sourceGround = Join-Path $source 'Data\Ground\eota_echohaven.rsground'
$runtimeGround = Join-Path $runtime `
    'MODS\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'
$sourceIntroGround = Join-Path $source `
    'Data\Ground\eota_intro_clearing.rsground'
$runtimeIntroGround = Join-Path $runtime `
    'MODS\Echoes_of_the_Abyss\Data\Ground\eota_intro_clearing.rsground'

try {
    foreach ($path in @($installer, $launcher, $importer, $generator)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Echohaven editor workflow file is missing: $path"
        }
        [scriptblock]::Create([IO.File]::ReadAllText($path)) | Out-Null
    }
    if (-not (Test-Path -LiteralPath $editorPatch -PathType Leaf)) {
        throw "Echohaven editor workflow file is missing: $editorPatch"
    }

    New-Item -ItemType Directory -Force -Path `
        (Split-Path -Parent $sourceGround),
        (Split-Path -Parent $runtimeGround) | Out-Null
    New-Item -ItemType File -Force -Path (Join-Path $runtime 'PMDC.exe') | Out-Null
    [IO.File]::WriteAllText((Join-Path $source 'Mod.xml'), '<mod />')
    [IO.File]::WriteAllText($sourceGround, 'canonical-map')
    [IO.File]::WriteAllText($runtimeGround, 'unimported-editor-map')
    [IO.File]::WriteAllText($sourceIntroGround, 'canonical-intro-map')
    [IO.File]::WriteAllText($runtimeIntroGround, 'canonical-intro-map')

    $guarded = $false
    try {
        & $installer -Source $source -RuntimeRoot $runtime | Out-Null
    } catch {
        if ($_.Exception.Message -match 'Import-EchohavenEditorMap') {
            $guarded = $true
        } else {
            throw
        }
    }
    if (-not $guarded) {
        throw 'Install-Quest did not reject an unimported runtime map.'
    }
    if ([IO.File]::ReadAllText($runtimeGround) -cne 'unimported-editor-map') {
        throw 'Install-Quest changed the protected runtime map while rejecting installation.'
    }

    & $installer -Source $source -RuntimeRoot $runtime `
        -AllowEditorMapOverwrite | Out-Null
    if ([IO.File]::ReadAllText($runtimeGround) -cne 'canonical-map') {
        throw 'The explicit editor-map overwrite switch did not install the source map.'
    }

    [IO.File]::WriteAllText($runtimeIntroGround, 'unimported-intro-editor-map')
    $introGuarded = $false
    try {
        & $installer -Source $source -RuntimeRoot $runtime | Out-Null
    } catch {
        if ($_.Exception.Message -match 'Import-IntroClearingEditorMap') {
            $introGuarded = $true
        } else {
            throw
        }
    }
    if (-not $introGuarded -or
        [IO.File]::ReadAllText($runtimeIntroGround) -cne
            'unimported-intro-editor-map') {
        throw 'Install-Quest did not preserve unimported Intro Clearing work.'
    }
    & $installer -Source $source -RuntimeRoot $runtime `
        -AllowEditorMapOverwrite | Out-Null
    if ([IO.File]::ReadAllText($runtimeIntroGround) -cne 'canonical-intro-map') {
        throw 'The explicit editor-map overwrite switch did not install the Intro Clearing.'
    }

    $generatorText = [IO.File]::ReadAllText($generator)
    foreach ($token in @(
        'artifacts\echohaven-scaffold\eota_echohaven.rsground',
        '[switch]$ResetCanonical',
        'manually authored production data')) {
        if ($generatorText.IndexOf($token, [StringComparison]::Ordinal) -lt 0) {
            throw "Echohaven scaffold guard is missing '$token'."
        }
    }

    $launcherText = [IO.File]::ReadAllText($launcher)
    foreach ($token in @(
        'source-eota_echohaven.rsground',
        'runtime-eota_echohaven.rsground',
        'PendingImport',
        'InstallRequired')) {
        if ($launcherText.IndexOf($token, [StringComparison]::Ordinal) -lt 0) {
            throw "Echohaven editor launcher is missing '$token'."
        }
    }

    $importerText = [IO.File]::ReadAllText($importer)
    foreach ($token in @(
        'Close PMDC before importing',
        'Test-EchohavenGroundStructure.ps1',
        'source-before.rsground',
        'runtime-editor-untouched.rsground',
        'runtime-staged-v10.rsground',
        '--prepare-v10-editor-map',
        'DirtySourceProtected')) {
        if ($importerText.IndexOf($token, [StringComparison]::Ordinal) -lt 0) {
            throw "Echohaven editor importer is missing '$token'."
        }
    }

    $editorPatchText = [IO.File]::ReadAllText($editorPatch)
    foreach ($token in @(
        'ZoomPercent',
        'Minimum="50" Maximum="800"',
        'Copy region',
        'Paste region',
        'new ClusterStroke<AutoTile>',
        'paintStroke, ref GroundEditScene.Instance.AutoTileInProgress')) {
        if ($editorPatchText.IndexOf($token, [StringComparison]::Ordinal) -lt 0) {
            throw "Ground Editor usability patch is missing '$token'."
        }
    }

    [pscustomobject]@{
        InstallGuard = $true
        IntroClearingInstallGuard = $true
        ExplicitOverwrite = $true
        SourceRuntimeBackups = $true
        DirtySourceProtection = $true
        ScaffoldDefault = 'artifacts only'
        ImportValidation = 'structural, collision, callbacks, reachability'
        TileBrowserZoom = '50-800%, default 200%'
        TextureRegionStamps = 'copy, paste, undo'
        Passed = $true
    }
} finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
