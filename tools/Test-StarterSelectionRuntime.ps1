[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$safePrefix = $runtime.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
$executable = Join-Path $runtime 'PMDC.exe'
$questRelative = 'MODS\Echoes_of_the_Abyss'
$baseSave = Join-Path $runtime 'SAVE\SAVE.rssv'
$stateRelatives = @("SAVE\$questRelative", "REPLAY\$questRelative",
    "RESCUE\$questRelative")
$snapshotName = 'eota-starter-state-' + [Guid]::NewGuid().ToString('N')
$preservedRoot = [IO.Path]::GetFullPath((Join-Path `
    -Path ([IO.Path]::GetTempPath()) -ChildPath $snapshotName))
$tempPrefix = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd(
    [IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
if (-not $preservedRoot.StartsWith($tempPrefix,
        [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Refusing to preserve starter-test state outside the temporary directory.'
}
if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the starter-selection runtime test.'
}
& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null

function Get-OptionalHash([string]$Path) {
    if (Test-Path -LiteralPath $Path) {
        return (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash
    }
    return $null
}

function Remove-TestState {
    foreach ($relative in $stateRelatives) {
        $target = [IO.Path]::GetFullPath((Join-Path $runtime $relative))
        if (-not $target.StartsWith($safePrefix,
            [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove test state outside '$runtime'."
        }
        if (Test-Path -LiteralPath $target) {
            Remove-Item -LiteralPath $target -Recurse -Force
        }
    }
}

function Preserve-TestState {
    foreach ($relative in $stateRelatives) {
        $source = [IO.Path]::GetFullPath((Join-Path $runtime $relative))
        if (-not (Test-Path -LiteralPath $source)) { continue }
        $destination = [IO.Path]::GetFullPath((Join-Path $preservedRoot $relative))
        if (-not $destination.StartsWith($preservedRoot +
                [IO.Path]::DirectorySeparatorChar,
                [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Refusing to preserve starter-test state outside its snapshot.'
        }
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) `
            -Force | Out-Null
        Copy-Item -LiteralPath $source -Destination $destination -Recurse -Force
    }
}

function Restore-TestState {
    Remove-TestState
    foreach ($relative in $stateRelatives) {
        $source = [IO.Path]::GetFullPath((Join-Path $preservedRoot $relative))
        if (-not (Test-Path -LiteralPath $source)) { continue }
        $destination = [IO.Path]::GetFullPath((Join-Path $runtime $relative))
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) `
            -Force | Out-Null
        Copy-Item -LiteralPath $source -Destination $destination -Recurse -Force
    }
    if (Test-Path -LiteralPath $preservedRoot) {
        Remove-Item -LiteralPath $preservedRoot -Recurse -Force
    }
}

function Stop-OwnedClient($Process) {
    if ($Process) {
        $Process.Refresh()
        if (-not $Process.HasExited) {
            Stop-Process -Id $Process.Id -Force
            $Process.WaitForExit()
        }
    }
    foreach ($client in @(Get-Process PMDC -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -and $_.Path -ieq $executable })) {
        Stop-Process -Id $client.Id -Force
        $client.WaitForExit()
    }
}

function Test-Starter([string]$Species) {
    Remove-TestState
    $token = [Guid]::NewGuid().ToString('N')
    $resultPath = Join-Path ([IO.Path]::GetTempPath()) `
        "eota-starter-$Species-$token.txt"
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $executable
    $info.Arguments = '-dev -lang de -quest Echoes_of_the_Abyss'
    $info.WorkingDirectory = $runtime
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
    foreach ($name in @('EOTA_AUTORUN_HERO', 'EOTA_AUTORUN_RESUME',
        'EOTA_STARTER_SELECTION_PROBE', 'EOTA_STARTER_SELECTION_PROBE_RESULT')) {
        $info.EnvironmentVariables.Remove($name)
    }
    $info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = "origin:$Species"
    $info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
    $info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_STARTER_SELECTION_PROBE'] = '1'
    $info.EnvironmentVariables['EOTA_STARTER_SELECTION_PROBE_RESULT'] = $resultPath
    $process = [Diagnostics.Process]::Start($info)
    try {
        $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
        while ([DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 500
            if (Test-Path -LiteralPath $resultPath) {
                try { $result = [IO.File]::ReadAllText($resultPath) }
                catch [IO.IOException] { continue }
                $pattern = '^\[EOTA\] starter_selection_probe_result starter=' +
                    [regex]::Escape($Species) +
                    ' level=5 active=1 assembly=0 unchosen=0 skills=[1-9][0-9]*$'
                if ($result -cmatch $pattern) { return $result }
            }
            $process.Refresh()
            if ($process.HasExited) { break }
        }
        throw "Starter-selection probe did not complete for '$Species'."
    } finally {
        Stop-OwnedClient $process
        Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
        Remove-TestState
    }
}

$baseHashBefore = Get-OptionalHash $baseSave
Preserve-TestState
try {
    $results = foreach ($species in @('phantump', 'numel', 'wimpod')) {
        Test-Starter $species
    }
} finally {
    Restore-TestState
}
if ($baseHashBefore -ne (Get-OptionalHash $baseSave)) {
    throw 'The base-game save changed during starter-selection testing.'
}

[pscustomobject]@{
    Starters = 'phantump,numel,wimpod'
    Cases = $results.Count
    StartLevel = 5
    ActiveMembers = 1
    AssemblyMembers = 0
    UnchosenCandidates = 0
    BaseSaveUnchanged = $true
    Passed = $true
}
