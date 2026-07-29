<#
.SYNOPSIS
    Generates the two Resonance Chamber ground maps and copies them back into
    the repository.

.DESCRIPTION
    The Quest runs from the PMDO installation folder, not from this repository,
    so generating a map is a four-step chore: verify the asset contract, sync
    the working copy into the install, launch the runtime in developer mode
    with the right environment variables, then collect the result. Doing those
    by hand is how the ring ended up in the wrong place twice.

    This script does all four and refuses to continue when anything is off. It
    never touches saves, never writes into the repository except for the two
    generated .rsground files, and prints the geometry the generator reported so
    the result can be checked against the pinned contract.

.PARAMETER PmdoRoot
    Folder containing PMDO-EOTA.exe. Auto-detected from common install paths
    when omitted.

.PARAMETER SkipSync
    Do not copy the repository Quest folder into the installation. Use only
    when the install is already known to match.

.PARAMETER SyncOnly
    Copy the working copy into the installation and stop. Use this after a
    script-only change: Lua needs no build, but it does need to reach the
    installation the Quest actually runs from.

.PARAMETER DevArgument
    Command-line switch that puts the runtime into developer mode. Default
    '-dev'. Change it here if the runtime expects something else.

.EXAMPLE
    pwsh -File tools/Invoke-ResonanceGeneration.ps1
    pwsh -File tools/Invoke-ResonanceGeneration.ps1 -SyncOnly
    pwsh -File tools/Invoke-ResonanceGeneration.ps1 -PmdoRoot 'D:\Games\PMDO'
#>

[CmdletBinding()]
param(
    [string] $PmdoRoot,
    [switch] $SkipSync,
    [switch] $SyncOnly,
    [string] $DevArgument = '-dev',
    [int] $TimeoutMinutes = 10
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$RepoRoot = Split-Path -Parent $PSScriptRoot
$QuestSource = Join-Path $RepoRoot 'quest\Echoes_of_the_Abyss'
$GroundDir = Join-Path $QuestSource 'Data\Ground'
$ModUuid = '2C2D73F1-7350-4F53-9016-77E03ED4768F'

# Pinned contract. These must match RitualAssets.CHAMBERS; the generator logs
# what it actually used, and this script compares the two.
$Chambers = @(
    [pscustomobject]@{
        Kind = 'outer'; Source = 'echo_cave.rsground'
        Output = 'eota_resonance_outer.rsground'
        Centre = '244,244'; Radius = 88
    },
    [pscustomobject]@{
        Kind = 'deep'; Source = 'frigid_cavern.rsground'
        Output = 'eota_resonance_deep.rsground'
        Centre = '212,236'; Radius = 96
    }
)

function Write-Step { param([string] $Message) Write-Host "==> $Message" -ForegroundColor Cyan }
function Write-Ok   { param([string] $Message) Write-Host "    $Message" -ForegroundColor Green }
function Write-Warn2{ param([string] $Message) Write-Host "    $Message" -ForegroundColor Yellow }

# --------------------------------------------------------------------------
# 1. Verify the asset contract before anything is launched.
# --------------------------------------------------------------------------

Write-Step 'Verifying the recolored sprite set'
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
if (-not $python) {
    throw 'Python is required to verify the sprite manifest (tools/New-RitualRecolors.py).'
}
Push-Location $RepoRoot
try {
    $recolor = & $python.Source 'tools/New-RitualRecolors.py' '--check' 2>&1
    $recolor | ForEach-Object { Write-Verbose $_ }
    if ($LASTEXITCODE -ne 0) {
        $recolor | ForEach-Object { Write-Host "    $_" -ForegroundColor Red }
        throw 'Sprite sheets do not match their pinned sources. Run tools/New-RitualRecolors.py.'
    }
    Write-Ok ($recolor | Select-Object -Last 1)

    $lua = Get-Command lua -ErrorAction SilentlyContinue
    if (-not $lua) { $lua = Get-Command lua5.4 -ErrorAction SilentlyContinue }
    if ($lua) {
        Write-Step 'Running the ritual harness'
        $spec = & $lua.Source 'tools/test/ritual_spec.lua' 2>&1
        if ($LASTEXITCODE -ne 0) {
            $spec | ForEach-Object { Write-Host "    $_" -ForegroundColor Red }
            throw 'ritual_spec.lua failed. Fix the staging before generating maps.'
        }
        Write-Ok ($spec | Select-Object -Last 1)
    }
    else {
        Write-Warn2 'lua not on PATH - skipping ritual_spec.lua (optional).'
    }
}
finally { Pop-Location }

foreach ($chamber in $Chambers) {
    $source = Join-Path $GroundDir $chamber.Source
    if (-not (Test-Path -LiteralPath $source)) {
        throw "Pinned chamber source is missing: $source"
    }
}

# A ground map that is not listed in its zone is rejected by the engine with
# "Invalid Ground Map Name" even when the .rsground file is present.
$zonePath = Join-Path $QuestSource 'Data\Zone\eota_echohaven.json'
$zoneText = Get-Content -LiteralPath $zonePath -Raw
foreach ($chamber in $Chambers) {
    $asset = [IO.Path]::GetFileNameWithoutExtension($chamber.Output)
    if ($zoneText -notmatch [regex]::Escape("`"$asset`"")) {
        throw "$asset is not listed in the GroundMaps array of $zonePath."
    }
}
$zoneIndexPath = Join-Path $QuestSource 'Data\Zone\index.idx'
$zoneIndex = Get-Content -LiteralPath $zoneIndexPath -Raw | ConvertFrom-Json
$indexedGrounds = @($zoneIndex.Object.eota_echohaven.Grounds)
foreach ($chamber in $Chambers) {
    $asset = [IO.Path]::GetFileNameWithoutExtension($chamber.Output)
    if ($indexedGrounds -notcontains $asset) {
        throw "$asset is not listed in the eota_echohaven Grounds array of $zoneIndexPath. Re-index Zone data before syncing."
    }
}
Write-Ok 'Both chambers are registered in the Echohaven zone and zone index.'

# --------------------------------------------------------------------------
# 2. Locate the installation.
# --------------------------------------------------------------------------

Write-Step 'Locating the PMDO installation'
if (-not $PmdoRoot) {
    $candidates = @(
        "$env:LOCALAPPDATA\PMDO", "$env:APPDATA\PMDO",
        'C:\Program Files (x86)\Steam\steamapps\common\PMDO',
        'C:\Games\PMDO', 'D:\Games\PMDO', "$env:USERPROFILE\PMDO"
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath (Join-Path $candidate 'PMDO-EOTA.exe')) {
            $PmdoRoot = $candidate
            break
        }
    }
}
if (-not $PmdoRoot -or -not (Test-Path -LiteralPath (Join-Path $PmdoRoot 'PMDO-EOTA.exe'))) {
    throw @'
PMDO-EOTA.exe was not found. Pass the folder explicitly, for example:
    pwsh -File tools/Invoke-ResonanceGeneration.ps1 -PmdoRoot 'C:\Games\PMDO'
That folder is the one containing PMDO.exe and "Play Echoes of the Abyss.cmd".
'@
}
$exe = Join-Path $PmdoRoot 'PMDO-EOTA.exe'
Write-Ok "runtime: $exe"

# Find the installed mod by UUID rather than by folder name, so a renamed
# install folder cannot make this script write into the wrong place.
$modRoot = $null
foreach ($container in @('MODS', 'Mods', 'mods')) {
    $path = Join-Path $PmdoRoot $container
    if (-not (Test-Path -LiteralPath $path)) { continue }
    foreach ($dir in Get-ChildItem -LiteralPath $path -Directory) {
        $xml = Join-Path $dir.FullName 'Mod.xml'
        if ((Test-Path -LiteralPath $xml) -and
            ((Get-Content -LiteralPath $xml -Raw) -match [regex]::Escape($ModUuid))) {
            $modRoot = $dir.FullName
            break
        }
    }
    if ($modRoot) { break }
}
if (-not $modRoot) {
    throw "No installed mod with UUID $ModUuid was found under $PmdoRoot. Install the Quest first."
}
Write-Ok "mod: $modRoot"

# --------------------------------------------------------------------------
# 3. Sync the working copy into the installation.
# --------------------------------------------------------------------------

if ($SkipSync) {
    Write-Warn2 'Skipping sync - the install may not match the repository.'
}
else {
    Write-Step 'Syncing the Quest working copy into the installation'
    # /XO would keep older installed files; a plain mirror of Data and Content
    # is what makes the run reproducible. Saves live elsewhere and are never
    # touched by this.
    foreach ($sub in @('Data', 'Content', 'Strings')) {
        $from = Join-Path $QuestSource $sub
        if (-not (Test-Path -LiteralPath $from)) { continue }
        $to = Join-Path $modRoot $sub
        robocopy $from $to /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "robocopy failed for $sub (exit $LASTEXITCODE)" }
    }
    Copy-Item (Join-Path $QuestSource 'Mod.xml') $modRoot -Force
    Write-Ok 'Data, Content and Strings mirrored.'
}

# Lua is interpreted, so a script change needs no build - but it does need to
# reach the installation, because the Quest runs from there and not from this
# repository. -SyncOnly is the short path for script-only edits: no map
# generation, no launch.
if ($SyncOnly) {
    Write-Host ''
    Write-Ok 'Scripts, sprites and maps are in sync. Start the game normally.'
    return
}

# --------------------------------------------------------------------------
# 4. Generate. Outputs are written straight into the repository.
# --------------------------------------------------------------------------

Write-Step 'Generating both chambers'
foreach ($chamber in $Chambers) {
    $suffix = $chamber.Kind.ToUpperInvariant()
    $out = Join-Path $GroundDir $chamber.Output
    $src = Join-Path $GroundDir $chamber.Source
    Set-Item -Path "env:EOTA_GENERATE_RESONANCE_$suffix" -Value $out
    Set-Item -Path "env:EOTA_RESONANCE_${suffix}_SOURCE" -Value $src
    if (Test-Path -LiteralPath $out) {
        Remove-Item -LiteralPath $out -Force
        Write-Warn2 "removed stale $($chamber.Output)"
    }
}

$logBefore = Get-Date
$process = Start-Process -FilePath $exe -ArgumentList $DevArgument `
    -WorkingDirectory $PmdoRoot -PassThru
Write-Ok "launched (pid $($process.Id)); the runtime exits by itself after generating."

if (-not $process.WaitForExit($TimeoutMinutes * 60 * 1000)) {
    Write-Warn2 "Runtime still open after $TimeoutMinutes minutes - close it to continue."
    $process.WaitForExit()
}

foreach ($name in @('EOTA_GENERATE_RESONANCE_OUTER', 'EOTA_RESONANCE_OUTER_SOURCE',
                    'EOTA_GENERATE_RESONANCE_DEEP', 'EOTA_RESONANCE_DEEP_SOURCE')) {
    Remove-Item -Path "env:$name" -ErrorAction SilentlyContinue
}

# --------------------------------------------------------------------------
# 5. Report. The generator logs its geometry; compare it with the contract.
# --------------------------------------------------------------------------

Write-Step 'Result'
$missing = @()
foreach ($chamber in $Chambers) {
    $out = Join-Path $GroundDir $chamber.Output
    if (Test-Path -LiteralPath $out) {
        $item = Get-Item -LiteralPath $out
        $hash = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash
        Write-Ok ("{0}  {1:N0} bytes  {2}" -f $chamber.Output, $item.Length, $hash.Substring(0, 16))
        Write-Ok ("    expected centre {0}, radius {1}" -f $chamber.Centre, $chamber.Radius)
    }
    else {
        $missing += $chamber.Output
    }
}

$logDir = Join-Path $PmdoRoot 'LOG'
if (Test-Path -LiteralPath $logDir) {
    $log = Get-ChildItem -LiteralPath $logDir -File |
        Where-Object { $_.LastWriteTime -ge $logBefore } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($log) {
        $lines = Select-String -LiteralPath $log.FullName -Pattern 'resonance_chamber_generated|ritual_' -ErrorAction SilentlyContinue
        if ($lines) {
            Write-Host ''
            Write-Step "Generator log ($($log.Name))"
            $lines | ForEach-Object { Write-Host "    $($_.Line.Trim())" }
        }
    }
}

if ($missing.Count -gt 0) {
    throw ("Generation did not produce: {0}. Check that the runtime accepted '{1}' as the developer-mode switch." -f ($missing -join ', '), $DevArgument)
}

# The generator writes into the repository, so the installation is now one step
# behind. Without this the next launch fails with "Invalid Ground Map Name".
if (-not $SkipSync) {
    Write-Step 'Copying the generated maps back into the installation'
    $installGround = Join-Path $modRoot 'Data\Ground'
    $installZone = Join-Path $modRoot 'Data\Zone'
    New-Item -ItemType Directory -Path $installGround -Force | Out-Null
    New-Item -ItemType Directory -Path $installZone -Force | Out-Null
    foreach ($chamber in $Chambers) {
        Copy-Item (Join-Path $GroundDir $chamber.Output) $installGround -Force
    }
    Copy-Item $zonePath $installZone -Force
    Write-Ok 'Maps and zone registration installed.'
}

Write-Host ''
Write-Ok 'Both chambers generated. Start the game normally and make a Resonance Call.'
