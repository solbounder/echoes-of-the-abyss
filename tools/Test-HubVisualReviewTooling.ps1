[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$launcher = Join-Path $PSScriptRoot 'Start-HubVisualReview.ps1'
$template = Join-Path $repoRoot 'docs\hub-visual-review-template.md'
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('eota-hub-review-' + [Guid]::NewGuid().ToString('N'))
$runtime = Join-Path $tempRoot 'runtime'
$output = Join-Path $tempRoot 'output'

try {
    foreach ($path in @($launcher, $template)) {
        if (-not (Test-Path -LiteralPath $path)) {
            throw "Hub visual-review tooling file is missing: $path"
        }
    }
    [scriptblock]::Create([IO.File]::ReadAllText($launcher)) | Out-Null
    [scriptblock]::Create([IO.File]::ReadAllText($MyInvocation.MyCommand.Path)) | Out-Null

    New-Item -ItemType Directory -Force -Path $runtime | Out-Null
    New-Item -ItemType File -Force -Path (Join-Path $runtime 'PMDC.exe') | Out-Null
    $legacySave = Join-Path $runtime 'SAVE\Echoes_of_the_Abyss\SAVE.rssv'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $legacySave) | Out-Null
    New-Item -ItemType File -Force -Path $legacySave | Out-Null
    $before = @(Get-ChildItem -LiteralPath $runtime -Recurse -Force).Count
    $plan = & $launcher -Tier 2 -Language en -RuntimeRoot $runtime `
        -OutputRoot $output -DryRun
    $after = @(Get-ChildItem -LiteralPath $runtime -Recurse -Force).Count

    if ($plan.Tier -ne 2 -or $plan.Language -cne 'en' -or
        $plan.LaunchArguments -cne '-dev -lang en -quest Echoes_of_the_Abyss' -or
        $plan.LaunchMode -cne 'fresh-unsaved' -or
        $plan.ScreenshotSource -notmatch '[\\/]SCREENSHOT$' -or
        $plan.SaveMutation -notmatch '^none' -or -not $plan.DryRun) {
        throw 'Hub visual-review dry-run contract changed.'
    }
    $currentSave = Join-Path $runtime `
        'SAVE\MODS\Echoes_of_the_Abyss\SAVE.rssv'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $currentSave) | Out-Null
    New-Item -ItemType File -Force -Path $currentSave | Out-Null
    $resumePlan = & $launcher -Tier 2 -Language en -RuntimeRoot $runtime `
        -OutputRoot $output -DryRun
    if ($resumePlan.LaunchMode -cne 'resume') {
        throw 'Hub visual review did not detect the current MODS Quest save namespace.'
    }
    if (Test-Path -LiteralPath $output) {
        throw 'Hub visual-review dry run created its output directory.'
    }
    if ($before -ne $after) {
        throw 'Hub visual-review dry run mutated its fake runtime.'
    }

    $launcherText = [IO.File]::ReadAllText($launcher)
    foreach ($token in @(
        'DivideByZeroException', 'LuaScriptException',
        '[Drawing.Image]::FromFile', '$image.Width -ge 1104',
        '$image.Height -eq 768', 'FullMapCapture = $hasFullMapCapture',
        'hub_visual_full_map_capture requested=true size=1104x768',
        'intro_visual_review_skipped persisted=false')) {
        if ($launcherText.IndexOf($token, [StringComparison]::Ordinal) -lt 0) {
            throw "Hub visual-review launcher is missing '$token'."
        }
    }

    $templateText = [IO.File]::ReadAllText($template)
    foreach ($token in @(
        '{{SESSION}}', '{{TIER_EXPECTED}}', '{{TIER_OBSERVED}}',
        '{{SCREENSHOTS}}', 'closed exterior boundary',
        'one understandable interaction target', '`PENDING`')) {
        if ($templateText.IndexOf($token, [StringComparison]::Ordinal) -lt 0) {
            throw "Hub visual-review template is missing '$token'."
        }
    }

    [pscustomobject]@{
        DryRun = $true
        Tier = $plan.Tier
        Language = $plan.Language
        ScreenshotDirectory = 'SCREENSHOT'
        RuntimeMutated = $false
        TemplateStatus = 'PENDING'
        Passed = $true
    }
} finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
