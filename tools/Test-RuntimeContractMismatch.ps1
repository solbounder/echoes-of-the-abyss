[CmdletBinding()]
param(
    [string]$OfficialExecutable = 'C:\src\pmd-eota\official-v0.8.12-audit\pmdc-extract\PMDO\PMDO.exe',
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [int]$TimeoutSeconds = 60
)

$ErrorActionPreference = 'Stop'
$official = [IO.Path]::GetFullPath($OfficialExecutable)
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$expectedOfficialHash = 'BE28B5D0636B49A2BCC55BF3BA461AD3BEC76D35FB9CDD1318F68E98697AA794'
if (-not (Test-Path -LiteralPath $official -PathType Leaf) -or (Get-FileHash -LiteralPath $official -Algorithm SHA256).Hash -cne $expectedOfficialHash) {
    throw 'The official PMDO 0.8.12 Windows x64 executable is missing or has the wrong hash.'
}
foreach ($required in @('Base\PathParams.xml', 'MODS\Echoes_of_the_Abyss\Mod.xml')) {
    if (-not (Test-Path -LiteralPath (Join-Path $runtime $required))) { throw "Runtime test root is missing: $required" }
}

function Get-TreeState([string]$Root) {
    if (-not (Test-Path -LiteralPath $Root)) { return @() }
    return @(Get-ChildItem -LiteralPath $Root -Recurse -File | Sort-Object FullName | ForEach-Object {
        [pscustomobject]@{ Path = $_.FullName.Substring($Root.Length); Length = $_.Length; SHA256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
    })
}

$saveRoot = Join-Path $runtime 'SAVE\MODS\Echoes_of_the_Abyss'
$stockTestExecutable = Join-Path $runtime 'PMDO-STOCK-TEST.exe'
if (Test-Path -LiteralPath $stockTestExecutable) { throw "Refusing to overwrite existing test executable: $stockTestExecutable" }
Copy-Item -LiteralPath $official -Destination $stockTestExecutable
$before = @(Get-TreeState $saveRoot) | ConvertTo-Json -Depth 3 -Compress
$logPath = Join-Path $runtime ('LOG\' + [DateTime]::Now.ToString('yyyy-MM-dd') + '.txt')
$initialLogLength = if (Test-Path -LiteralPath $logPath) { (Get-Item -LiteralPath $logPath).Length } else { 0 }
$appDataRoot = $runtime.TrimEnd('\', '/') + '/'
$process = $null
try {
    $process = Start-Process -FilePath $stockTestExecutable -WorkingDirectory $runtime -ArgumentList @('-dev', '-lang', 'en', '-appdata', ('"' + $appDataRoot + '"'), '-quest', 'Echoes_of_the_Abyss') -WindowStyle Hidden -PassThru
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $marker = $null
    while ([DateTime]::UtcNow -lt $deadline) {
        if (Test-Path -LiteralPath $logPath) {
            $stream = [IO.File]::Open($logPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
            try {
                if ($stream.Length -gt $initialLogLength) {
                    $stream.Position = $initialLogLength
                    $reader = [IO.StreamReader]::new($stream)
                    try { $tail = $reader.ReadToEnd() } finally { $reader.Dispose() }
                    if ($tail -match '\[EOTA\] incompatible runtime: install PMDO-EOTA for PMDO 0\.8\.12') { $marker = $Matches[0]; break }
                }
            } finally { $stream.Dispose() }
        }
        if ($process.HasExited) { break }
        Start-Sleep -Milliseconds 250
    }
    if ($null -eq $marker) { throw 'Stock PMDO did not emit the exact EOTA runtime-contract failure marker.' }
} finally {
    if ($null -ne $process -and -not $process.HasExited) { Stop-Process -Id $process.Id -Force; $process.WaitForExit() }
    if (Test-Path -LiteralPath $stockTestExecutable) { Remove-Item -LiteralPath $stockTestExecutable -Force }
}
$after = @(Get-TreeState $saveRoot) | ConvertTo-Json -Depth 3 -Compress
if ($before -cne $after) { throw 'Stock PMDO mutated the EOTA save tree before rejecting the runtime contract.' }
if ((Get-FileHash -LiteralPath $official -Algorithm SHA256).Hash -cne $expectedOfficialHash) { throw 'Official PMDO executable changed during the negative test.' }

[pscustomobject]@{ Result = 'Pass'; Marker = $marker; SaveMutation = $false; OfficialSha256 = $expectedOfficialHash }
