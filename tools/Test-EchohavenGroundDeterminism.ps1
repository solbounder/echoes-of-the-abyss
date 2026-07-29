[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$GroundPath = (Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'),
    [int]$TimeoutSeconds = 180
)

$ErrorActionPreference = 'Stop'
$expectedScaffoldHash = '0493C456C71DA78B2A4F26278DA6FC94E0759C6C6CAB2C8DA1A26A48648E6A47'
$importer = Join-Path $PSScriptRoot 'New-EchohavenGround.ps1'
$ground = [IO.Path]::GetFullPath($GroundPath)
$tempParent = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$tempRoot = Join-Path $tempParent ('eota-ground-determinism-' + [Guid]::NewGuid().ToString('N'))
$firstDirectory = Join-Path $tempRoot 'first'
$secondDirectory = Join-Path $tempRoot 'second'
$firstOutput = Join-Path $firstDirectory 'eota_echohaven.rsground'
$secondOutput = Join-Path $secondDirectory 'eota_echohaven.rsground'
$versionedSnapshot = Join-Path $tempRoot 'versioned-before.rsground'

function Test-FilesByteEqual([string]$LeftPath, [string]$RightPath) {
    $left = Get-Item -LiteralPath $LeftPath
    $right = Get-Item -LiteralPath $RightPath
    if ($left.Length -ne $right.Length) {
        return $false
    }

    $leftStream = [IO.File]::OpenRead($left.FullName)
    $rightStream = [IO.File]::OpenRead($right.FullName)
    try {
        $leftBuffer = New-Object byte[] 65536
        $rightBuffer = New-Object byte[] 65536
        while ($true) {
            $leftRead = $leftStream.Read($leftBuffer, 0, $leftBuffer.Length)
            $rightRead = $rightStream.Read($rightBuffer, 0, $rightBuffer.Length)
            if ($leftRead -ne $rightRead) {
                return $false
            }
            if ($leftRead -eq 0) {
                return $true
            }
            for ($index = 0; $index -lt $leftRead; $index++) {
                if ($leftBuffer[$index] -ne $rightBuffer[$index]) {
                    return $false
                }
            }
        }
    } finally {
        $leftStream.Dispose()
        $rightStream.Dispose()
    }
}

function Invoke-IsolatedImport([string]$Destination) {
    $attemptTimeout = [Math]::Min($TimeoutSeconds, 60)
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        Remove-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue
        try {
            & $importer -RuntimeRoot $RuntimeRoot -UpstreamRoot $UpstreamRoot `
                -TimeoutSeconds $attemptTimeout -OutputPath $Destination | Out-Null
            return
        } catch {
            if ($attempt -eq 3) { throw }
            if (Get-Process PMDC -ErrorAction SilentlyContinue) {
                throw 'Deterministic importer leaked a PMDC client after failure.'
            }
            Write-Warning ("Isolated Echohaven import attempt $attempt failed; " +
                'retrying after PMDC startup cleanup: ' + $_.Exception.Message)
            Start-Sleep -Milliseconds 1000
        }
    }
}

if (-not (Test-Path -LiteralPath $importer)) {
    throw "Echohaven ground importer is missing at '$importer'."
}
if (-not (Test-Path -LiteralPath $ground)) {
    throw "Versioned Echohaven ground is missing at '$ground'."
}
if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before running the deterministic Echohaven ground import test.'
}

$versionedHashBefore = (Get-FileHash -Algorithm SHA256 -LiteralPath $ground).Hash

try {
    [IO.Directory]::CreateDirectory($firstDirectory) | Out-Null
    [IO.Directory]::CreateDirectory($secondDirectory) | Out-Null
    Copy-Item -LiteralPath $ground -Destination $versionedSnapshot

    Invoke-IsolatedImport $firstOutput
    Start-Sleep -Milliseconds 1000
    Invoke-IsolatedImport $secondOutput

    if (-not (Test-Path -LiteralPath $firstOutput) -or
        -not (Test-Path -LiteralPath $secondOutput)) {
        throw 'The deterministic importer did not create both isolated outputs.'
    }

    $firstHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $firstOutput).Hash
    $secondHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $secondOutput).Hash
    $versionedHashAfter = (Get-FileHash -Algorithm SHA256 -LiteralPath $ground).Hash
    $importBytesIdentical = Test-FilesByteEqual $firstOutput $secondOutput
    $scaffoldMatchesCanonical = Test-FilesByteEqual $firstOutput $ground
    $versionedMapUnchanged =
        $versionedHashAfter -ceq $versionedHashBefore -and
        (Test-FilesByteEqual $versionedSnapshot $ground)

    if ($firstHash -cne $expectedScaffoldHash -or
        $secondHash -cne $expectedScaffoldHash -or
        $firstHash -cne $secondHash -or -not $importBytesIdentical) {
        throw "Echohaven imports differ. First '$firstHash', second '$secondHash', byte-identical '$importBytesIdentical'."
    }
    if (-not $versionedMapUnchanged) {
        throw 'The isolated deterministic import mutated the versioned Echohaven ground.'
    }

    [pscustomobject]@{
        FirstSHA256 = $firstHash
        SecondSHA256 = $secondHash
        VersionedSHA256 = $versionedHashAfter
        Bytes = (Get-Item -LiteralPath $firstOutput).Length
        ImportBytesIdentical = $importBytesIdentical
        ScaffoldMatchesCanonical = $scaffoldMatchesCanonical
        VersionedMapUnchanged = $versionedMapUnchanged
        IsolatedDestinations = $true
        Passed = $true
    }
} finally {
    $resolvedTempRoot = [IO.Path]::GetFullPath($tempRoot)
    $safePrefix = $tempParent.TrimEnd([IO.Path]::DirectorySeparatorChar) +
        [IO.Path]::DirectorySeparatorChar
    $safeLeaf = [IO.Path]::GetFileName($resolvedTempRoot).StartsWith(
        'eota-ground-determinism-', [StringComparison]::Ordinal)
    if (-not $resolvedTempRoot.StartsWith($safePrefix, [StringComparison]::OrdinalIgnoreCase) -or
        -not $safeLeaf) {
        throw "Refusing to remove unexpected deterministic-import path '$resolvedTempRoot'."
    }
    if (Test-Path -LiteralPath $resolvedTempRoot) {
        Remove-Item -LiteralPath $resolvedTempRoot -Recurse -Force
    }
}
