[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 180
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$safePrefix = $runtime.TrimEnd([IO.Path]::DirectorySeparatorChar) +
    [IO.Path]::DirectorySeparatorChar
$executable = Join-Path $runtime 'PMDO-EOTA.exe'
if (-not (Test-Path -LiteralPath $executable -PathType Leaf)) {
    $executable = Join-Path $runtime 'PMDC.exe'
}
if (-not (Test-Path -LiteralPath $executable -PathType Leaf)) {
    throw "PMDO runtime not found at '$runtime'."
}
if (Get-Process PMDC, PMDO-EOTA -ErrorAction SilentlyContinue) {
    throw 'Close PMDO before running the dungeon-shop runtime smoke.'
}

& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null
$questRelative = 'MODS\Echoes_of_the_Abyss'
$questSaveRoot = [IO.Path]::GetFullPath((Join-Path $runtime "SAVE\$questRelative"))
if (-not $questSaveRoot.StartsWith($safePrefix,
    [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to clean test state outside '$runtime'."
}
$token = [Guid]::NewGuid().ToString('N')
$resultPath = Join-Path $runtime "LOG\eota-dungeon-shop-$token.result"
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $resultPath) |
    Out-Null

$info = New-Object Diagnostics.ProcessStartInfo
$info.FileName = $executable
$info.Arguments = '-dev -lang en -quest Echoes_of_the_Abyss'
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $true
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
$info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
$info.EnvironmentVariables['EOTA_AUTORUN_HERO'] = 'origin:phantump'
$info.EnvironmentVariables['EOTA_GROUND_OBJECT_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_CAMPAIGN_RUNTIME_PROBE'] = 'shop'
$info.EnvironmentVariables['EOTA_DUNGEON_SHOP_RUNTIME_PROBE'] = '1'
$info.EnvironmentVariables['EOTA_DUNGEON_SHOP_RUNTIME_RESULT'] = $resultPath

$process = $null
try {
    if (Test-Path -LiteralPath $questSaveRoot) {
        Remove-Item -LiteralPath $questSaveRoot -Recurse -Force
    }
    $process = [Diagnostics.Process]::Start($info)
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $marker = $null
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $resultPath -PathType Leaf) {
            try { $marker = [IO.File]::ReadAllText($resultPath) }
            catch [IO.IOException] { continue }
            if ($marker -match '^\[EOTA\] dungeon_shop_runtime_probe zone=eota_bramble_woods floor=3 status=true stock=3 shop_tiles=[1-9][0-9]* keeper=kecleon level=100 interaction=true$') {
                break
            }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if ($marker -notmatch '^\[EOTA\] dungeon_shop_runtime_probe ') {
        $tail = if (Test-Path -LiteralPath $logPath) {
            (Get-Content -LiteralPath $logPath -Tail 80) -join [Environment]::NewLine
        } else { '<no runtime log>' }
        throw "Dungeon-shop runtime smoke did not complete.`n$tail"
    }
    if ($marker -notmatch ' status=true stock=3 shop_tiles=[1-9][0-9]* keeper=kecleon level=100 interaction=true$') {
        throw "Dungeon-shop runtime smoke returned an invalid marker: $marker"
    }
    [pscustomobject]@{
        Dungeon = 'eota_bramble_woods'
        Floor = 3
        SecurityStatus = $true
        Stock = 3
        KecleonLevel = 100
        Interaction = $true
        Marker = $marker
        Passed = $true
    }
} finally {
    if ($process) {
        $process.Refresh()
        if (-not $process.HasExited) {
            Stop-Process -Id $process.Id -Force
            $process.WaitForExit()
        }
    }
    if (Test-Path -LiteralPath $questSaveRoot) {
        Remove-Item -LiteralPath $questSaveRoot -Recurse -Force
    }
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
}
