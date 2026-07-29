[CmdletBinding()]
param(
    [ValidateRange(0, 5)]
    [int]$Tier = 0,
    [ValidateSet('de', 'en')]
    [string]$Language = 'de',
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$OutputRoot,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path $repoRoot 'artifacts\hub-visual-review'
}

$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$output = [IO.Path]::GetFullPath($OutputRoot)
$executable = Join-Path $runtime 'PMDC.exe'
$questManifest = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Mod.xml'
$installer = Join-Path $PSScriptRoot 'Install-Quest.ps1'
$template = Join-Path $repoRoot 'docs\hub-visual-review-template.md'
$screenshotRoot = Join-Path $runtime 'SCREENSHOT'
$questSave = Join-Path $runtime 'SAVE\MODS\Echoes_of_the_Abyss\SAVE.rssv'
$launchMode = if (Test-Path -LiteralPath $questSave) { 'resume' } else { 'fresh-unsaved' }
$arguments = "-dev -lang $Language -quest Echoes_of_the_Abyss"
$running = @(Get-Process PMDC -ErrorAction SilentlyContinue)
$blockers = @()

foreach ($required in @($questManifest, $installer, $template, $executable)) {
    if (-not (Test-Path -LiteralPath $required)) {
        $blockers += "Missing required path: $required"
    }
}
if ($running.Count -gt 0) {
    $blockers += 'Close PMDC before starting hub visual review.'
}

$plan = [pscustomobject]@{
    Tier = $Tier
    Language = $Language
    RuntimeRoot = $runtime
    Executable = $executable
    LaunchArguments = $arguments
    LaunchMode = $launchMode
    ScreenshotSource = $screenshotRoot
    OutputRoot = $output
    SaveMutation = 'none by launcher or tier-preview hook'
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

& $installer -RuntimeRoot $runtime | Out-Null

$baseline = @{}
if (Test-Path -LiteralPath $screenshotRoot) {
    foreach ($file in @(Get-ChildItem -LiteralPath $screenshotRoot -File -Filter '*.png')) {
        $baseline[$file.FullName] = $true
    }
}

$sessionId = '{0:yyyyMMdd-HHmmss-fff}-tier{1}-{2}' -f [DateTime]::UtcNow, $Tier, $Language
$sessionDirectory = Join-Path $output $sessionId
New-Item -ItemType Directory -Force -Path $sessionDirectory | Out-Null
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)
$logOffset = if (Test-Path -LiteralPath $logPath) {
    (Get-Item -LiteralPath $logPath).Length
} else { 0L }

Write-Host 'Echohaven visual review is ready.'
Write-Host '1. The game enters Echohaven automatically in a non-persistent preview.'
Write-Host '2. Inspect the central view, all stations, and all four edges/corners.'
Write-Host '3. Optionally use Dev Controls -> Data -> Edit Ground for overlays.'
Write-Host '4. The Dev-only review hook creates the native 1104x768 full-map capture.'
Write-Host '5. Close PMDC after the visual inspection.'
Write-Host "Requested non-persistent town preview rank: $Tier."

$info = New-Object Diagnostics.ProcessStartInfo
$info.FileName = $executable
$info.Arguments = $arguments
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $false
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Normal
$info.EnvironmentVariables['EOTA_HUB_VISUAL_REVIEW'] = '1'
$info.EnvironmentVariables['EOTA_HUB_VISUAL_TIER'] = [string]$Tier
foreach ($name in @(
    'EOTA_AUTORUN_HERO', 'EOTA_AUTORUN_OUTCOME', 'EOTA_AUTORUN_RESUME',
    'EOTA_INTRO_PROBE', 'EOTA_GROUND_OBJECT_PROBE',
    'EOTA_HUB_LAYOUT_PROBE', 'EOTA_HUB_LAYOUT_PROBE_RESULT')) {
    $info.EnvironmentVariables.Remove($name)
}
if ($launchMode -eq 'resume') {
    $info.EnvironmentVariables['EOTA_AUTORUN_RESUME'] = '1'
} else {
    $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
}
$process = [Diagnostics.Process]::Start($info)
$process.WaitForExit()

$newScreenshots = @()
if (Test-Path -LiteralPath $screenshotRoot) {
    $newScreenshots = @(Get-ChildItem -LiteralPath $screenshotRoot -File -Filter '*.png' |
        Where-Object { -not $baseline.ContainsKey($_.FullName) } |
        Sort-Object Name)
}
if ($newScreenshots.Count -eq 0) {
    throw "No new F11 PNG was created in '$screenshotRoot'; visual review is incomplete."
}

Add-Type -AssemblyName System.Drawing
function Test-CompleteMapCapture([string]$Path) {
    $bitmap = New-Object Drawing.Bitmap($Path)
    try {
        # PMDC records the full-map render in the active 16:9 backbuffer.  A
        # 1104px-wide map is therefore captured in either its native buffer or
        # the runtime's 1296px review buffer; completeness is decided by the
        # black-region scan below, not by an exact screenshot width.
        if ($bitmap.Width -lt 1104 -or $bitmap.Height -ne 768) { return $false }
        $black = 0
        $samples = 0
        for ($y = 0; $y -lt $bitmap.Height; $y += 8) {
            for ($x = 0; $x -lt $bitmap.Width; $x += 8) {
                $pixel = $bitmap.GetPixel($x, $y)
                if ($pixel.A -le 2 -or
                    ($pixel.R -le 2 -and $pixel.G -le 2 -and $pixel.B -le 2)) {
                    $black++
                }
                $samples++
            }
        }
        return ($black / $samples) -lt 0.01
    } finally {
        $bitmap.Dispose()
    }
}

$acceptedScreenshots = @($newScreenshots | Where-Object {
    Test-CompleteMapCapture $_.FullName
})
if ($acceptedScreenshots.Count -eq 0) {
    throw "Every new full-map capture contained missing/black map regions; raw captures remain in '$screenshotRoot'."
}

$copied = @()
foreach ($file in $acceptedScreenshots) {
    $destination = Join-Path $sessionDirectory $file.Name
    Copy-Item -LiteralPath $file.FullName -Destination $destination
    $copied += $destination
}

$sessionLog = ''
if (Test-Path -LiteralPath $logPath) {
    $stream = [IO.File]::Open($logPath, [IO.FileMode]::Open, [IO.FileAccess]::Read,
        [IO.FileShare]::ReadWrite)
    try {
        if ($stream.Length -ge $logOffset) {
            $stream.Position = $logOffset
        }
        $reader = New-Object IO.StreamReader($stream)
        try { $sessionLog = $reader.ReadToEnd() } finally { $reader.Dispose() }
    } finally {
        $stream.Dispose()
    }
}
$tierMatches = [regex]::Matches($sessionLog,
    '\[EOTA\] hub_visual_preview rank=([0-5])')
if ($tierMatches.Count -eq 0) {
    throw 'The runtime did not report a hub visual rank; Save and Test was not verified.'
}
$observedTier = [int]$tierMatches[$tierMatches.Count - 1].Groups[1].Value
if ($observedTier -ne $Tier) {
    throw "Hub visual preview mismatch: requested tier $Tier, observed tier $observedTier."
}
if ($sessionLog.IndexOf(
        '[EOTA] hub_visual_full_map_capture requested=true size=1104x768',
        [StringComparison]::Ordinal) -lt 0) {
    throw 'The runtime did not request its native 1104x768 full-map capture.'
}
if ($sessionLog.IndexOf(
        '[EOTA] intro_visual_review_skipped persisted=false',
        [StringComparison]::Ordinal) -lt 0) {
    throw 'The visual-review session did not prove its non-persistent intro bypass.'
}
foreach ($failure in @(
    'Exception Depth:', 'LuaScriptException', 'DivideByZeroException',
    'divide by zero', 'division by zero', 'attempted to divide by zero')) {
    if ($sessionLog.IndexOf($failure, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
        throw "Hub visual review log contains '$failure'; captures were retained at '$sessionDirectory'."
    }
}

$captureDimensions = @()
$hasFullMapCapture = $false
foreach ($capture in $copied) {
    $image = [Drawing.Image]::FromFile($capture)
    try {
        $dimensions = '{0}x{1}' -f $image.Width, $image.Height
        $captureDimensions += $dimensions
        if ($image.Width -ge 1104 -and $image.Height -eq 768) {
            $hasFullMapCapture = $true
        }
    } finally {
        $image.Dispose()
    }
}
if (-not $hasFullMapCapture) {
    throw "No complete full-map capture was found at '$sessionDirectory'."
}

$screenshotList = ($copied | ForEach-Object { '- `' + [IO.Path]::GetFileName($_) + '`' }) -join [Environment]::NewLine
$review = [IO.File]::ReadAllText($template, [Text.Encoding]::UTF8)
$review = $review.Replace('{{SESSION}}', $sessionId)
$review = $review.Replace('{{DATE}}', [DateTime]::UtcNow.ToString('o'))
$review = $review.Replace('{{TIER_EXPECTED}}', [string]$Tier)
$review = $review.Replace('{{TIER_OBSERVED}}', [string]$observedTier)
$review = $review.Replace('{{LANGUAGE}}', $Language)
$review = $review.Replace('{{SCREENSHOTS}}', $screenshotList)
[IO.File]::WriteAllText((Join-Path $sessionDirectory 'review.md'), $review,
    (New-Object Text.UTF8Encoding($false)))

if ($process.ExitCode -ne 0) {
    throw "PMDC exited with code $($process.ExitCode); captures were retained at '$sessionDirectory'."
}

[pscustomobject]@{
    SessionDirectory = $sessionDirectory
    Tier = $Tier
    ObservedTier = $observedTier
    Language = $Language
    LaunchArguments = $arguments
    LaunchMode = $launchMode
    ScreenshotSource = $screenshotRoot
    ScreenshotCount = $copied.Count
    Screenshots = @($copied)
    CaptureDimensions = @($captureDimensions)
    FullMapCapture = $hasFullMapCapture
    CleanSessionLog = $true
    SaveMutation = 'none by launcher or tier-preview hook'
    Status = 'PENDING visual review'
}
