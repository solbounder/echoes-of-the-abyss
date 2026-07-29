[CmdletBinding()]
param(
    [ValidateSet('de', 'en')]
    [string]$Language = 'de',
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$executable = Join-Path $runtime 'PMDC.exe'
$installer = Join-Path $PSScriptRoot 'Install-Quest.ps1'
$questSave = Join-Path $runtime 'SAVE\MODS\Echoes_of_the_Abyss\SAVE.rssv'
$launchMode = if (Test-Path -LiteralPath $questSave) { 'resume' } else { 'fresh-unsaved' }
$arguments = "-dev -lang $Language -quest Echoes_of_the_Abyss"
$blockers = @()

foreach ($required in @($executable, $installer,
        (Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Mod.xml'))) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        $blockers += "Missing required file: $required"
    }
}
if (@(Get-Process PMDC -ErrorAction SilentlyContinue).Count -gt 0) {
    $blockers += 'Close PMDC before starting the Story cutscene review.'
}

$plan = [pscustomobject]@{
    Language = $Language
    RuntimeRoot = $runtime
    Executable = $executable
    LaunchArguments = $arguments
    LaunchMode = $launchMode
    SceneCount = 13
    StateMutation = if ($launchMode -eq 'resume') {
        'none by review menu'
    } else {
        'creates a disposable development quest save to reach the review menu'
    }
    ReadyToLaunch = ($blockers.Count -eq 0)
    Blockers = @($blockers)
    DryRun = [bool]$DryRun
}
if ($DryRun) { return $plan }
if ($blockers.Count -gt 0) {
    throw ($blockers -join [Environment]::NewLine)
}

& $installer -RuntimeRoot $runtime | Out-Null

Write-Host 'The Story cutscene review is ready.'
Write-Host 'Choose any chapter from the list and close the list with Cancel.'
Write-Host 'The review does not mark chapters as seen or award progress.'

$info = [Diagnostics.ProcessStartInfo]::new()
$info.FileName = $executable
$info.Arguments = $arguments
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $false
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Normal
$info.EnvironmentVariables['EOTA_STORY_REVIEW'] = '1'
foreach ($name in @(
    'EOTA_AUTORUN_HERO', 'EOTA_AUTORUN_OUTCOME', 'EOTA_AUTORUN_RESUME',
    'EOTA_INTRO_PROBE', 'EOTA_GROUND_OBJECT_PROBE',
    'EOTA_HUB_LAYOUT_PROBE', 'EOTA_HUB_LAYOUT_PROBE_RESULT',
    'EOTA_HUB_VISUAL_REVIEW', 'EOTA_CAMPAIGN_RUNTIME_PROBE')) {
    $info.EnvironmentVariables.Remove($name)
}
if ($launchMode -eq 'resume') {
    $info.EnvironmentVariables['EOTA_AUTORUN_RESUME'] = '1'
} else {
    $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
}

$process = [Diagnostics.Process]::Start($info)
[pscustomobject]@{
    ProcessId = $process.Id
    SceneCount = 13
    Language = $Language
    LaunchMode = $launchMode
    Started = $true
}
