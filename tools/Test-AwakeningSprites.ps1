[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64-eota-v6-full-20260720'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$questRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'
$manifestPath = Join-Path $repoRoot 'assets\source\spritecollab\awakening-forms.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json

function Read-IndexNode(
    [IO.BinaryReader]$Reader,
    [string]$Path,
    [Collections.Generic.Dictionary[string,long]]$Positions
) {
    $position = $Reader.ReadInt64()
    $count = $Reader.ReadInt32()
    if ($position -gt 0) { $Positions[$Path] = $position }
    for ($index = 0; $index -lt $count; $index++) {
        $id = $Reader.ReadInt32()
        $childPath = if ([string]::IsNullOrEmpty($Path)) {
            [string]$id
        } else {
            $Path + '/' + [string]$id
        }
        Read-IndexNode $Reader $childPath $Positions
    }
}

function Get-PackPayloads([string]$Path) {
    $bytes = [IO.File]::ReadAllBytes($Path)
    $positions = [Collections.Generic.Dictionary[string,long]]::new(
        [StringComparer]::Ordinal)
    $stream = [IO.MemoryStream]::new($bytes, $false)
    $reader = [IO.BinaryReader]::new($stream)
    try { Read-IndexNode $reader '' $positions } finally {
        $reader.Dispose()
        $stream.Dispose()
    }
    $ordered = @($positions.GetEnumerator() | Sort-Object Value)
    $result = @{}
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        for ($index = 0; $index -lt $ordered.Count; $index++) {
            $start = [int]$ordered[$index].Value
            $end = if ($index + 1 -lt $ordered.Count) {
                [int]$ordered[$index + 1].Value
            } else { $bytes.Length }
            if ($end -le $start) {
                throw "Invalid payload offsets in '$Path'."
            }
            $hash = $sha.ComputeHash($bytes, $start, $end - $start)
            $result[$ordered[$index].Key] =
                ([BitConverter]::ToString($hash)).Replace('-', '')
        }
    } finally { $sha.Dispose() }
    return $result
}

if ($manifest.schemaVersion -ne 1 -or
    $manifest.commit -cne '466f853e154ce5e68423794eaef5957541795c08' -or
    $manifest.pmdoRawAssetCommit -cne '03c80dad937911572f8fb19903771a47956fc696' -or
    $manifest.license -cne 'CC BY-NC 4.0' -or
    @($manifest.forms).Count -ne 5) {
    throw 'Awakening sprite source manifest is outside its pinned contract.'
}

$questChara = Join-Path $questRoot 'Content\Chara'
$expectedDex = @($manifest.forms | ForEach-Object { [int]$_.dex } | Sort-Object)
$indexPath = Join-Path $questChara 'index.idx'
if ((Get-FileHash -LiteralPath $indexPath -Algorithm SHA256).Hash -cne
    [string]$manifest.indexSha256) {
    throw 'Awakening Chara index hash does not match its manifest.'
}
$indexPositions = [Collections.Generic.Dictionary[string,long]]::new(
    [StringComparer]::Ordinal)
$indexStream = [IO.File]::OpenRead($indexPath)
$indexReader = [IO.BinaryReader]::new($indexStream)
try { Read-IndexNode $indexReader '' $indexPositions } finally {
    $indexReader.Dispose()
    $indexStream.Dispose()
}
$actualDex = @($indexPositions.Keys | ForEach-Object {
    [int]($_ -split '/')[0]
} | Sort-Object -Unique)
if (($expectedDex -join ',') -cne ($actualDex -join ',')) {
    throw 'Awakening Chara index does not contain exactly the five approved species.'
}

foreach ($form in @($manifest.forms)) {
    $dex = [int]$form.dex
    $output = Join-Path $questChara "$dex.chara"
    $base = Join-Path $RuntimeRoot "Content\Chara\$dex.chara"
    if ((Get-FileHash -LiteralPath $output -Algorithm SHA256).Hash -cne
        [string]$form.outputSha256) {
        throw "Generated Awakening pack hash drifted for $($form.species)."
    }
    $outputPayloads = Get-PackPayloads $output
    $basePayloads = Get-PackPayloads $base
    if (-not $outputPayloads.ContainsKey('1')) {
        throw "Mega form sprite is missing from generated pack: $($form.species)/1."
    }
    if ([bool]$form.shiny -and -not $outputPayloads.ContainsKey('1/1')) {
        throw "Expected shiny Mega form is missing: $($form.species)/1/1."
    }
    if (-not [bool]$form.shiny -and $outputPayloads.ContainsKey('1/1')) {
        throw "Manifest forbids an unverified shiny Mega form: $($form.species)/1/1."
    }
    foreach ($path in $basePayloads.Keys) {
        if ($path -ceq '1' -or $path.StartsWith('1/', [StringComparison]::Ordinal)) {
            continue
        }
        if (-not $outputPayloads.ContainsKey($path) -or
            $outputPayloads[$path] -cne $basePayloads[$path]) {
            throw "Non-target sprite payload changed for $($form.species)/$path."
        }
    }
}

$licensePath = Join-Path $questRoot 'Licenses\SpriteCollab-CC-BY-NC-4.0.md'
$attributionPath = Join-Path $questRoot 'ATTRIBUTION.md'
if (-not (Test-Path -LiteralPath $licensePath -PathType Leaf) -or
    (Get-Content -LiteralPath $licensePath -Raw).IndexOf(
        'Attribution-NonCommercial 4.0 International',
        [StringComparison]::Ordinal) -lt 0) {
    throw 'SpriteCollab CC BY-NC 4.0 license is missing.'
}
$attribution = Get-Content -LiteralPath $attributionPath -Raw
foreach ($needle in @(
        [string]$manifest.commit, 'baronessfaron', 'Pokejavi.',
        'JFain', 'Top_Kec', 'Emmuffin', 'noncommercial')) {
    if ($attribution.IndexOf($needle, [StringComparison]::OrdinalIgnoreCase) -lt 0) {
        throw "SpriteCollab attribution is missing '$needle'."
    }
}

[pscustomobject]@{
    Commit = [string]$manifest.commit
    Packs = @($manifest.forms).Count
    Forms = '208/1,248/1,308/1,310/1,334/1'
    NonTargetPayloadsPreserved = $true
    Passed = $true
}
