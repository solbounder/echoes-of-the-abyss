[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$OutputPath,
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $OutputPath = Join-Path $repoRoot `
        'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss\recruitment_catalog.lua'
}

$expectedDumpAssetCommit = '9d864d1425f002b051e7a54fffc639988d8ef9c9'
$expectedGameVersion = '0.8.12.0'
$dumpAsset = Join-Path ([IO.Path]::GetFullPath($UpstreamRoot)) 'DumpAsset'
$monsterRoot = Join-Path $dumpAsset 'Data\Monster'
$output = [IO.Path]::GetFullPath($OutputPath)
if (-not (Test-Path -LiteralPath $monsterRoot)) {
    throw "Pinned DumpAsset monster data is missing at '$monsterRoot'."
}

$actualCommit = (& git -C $dumpAsset rev-parse HEAD).Trim()
if ($LASTEXITCODE -ne 0 -or $actualCommit -cne $expectedDumpAssetCommit) {
    throw "Expected DumpAsset $expectedDumpAssetCommit, got '$actualCommit'."
}

function Get-Rarity([int]$JoinRate) {
    if ($JoinRate -ge 50) { return 'common' }
    if ($JoinRate -ge 20) { return 'uncommon' }
    if ($JoinRate -ge 1) { return 'rare' }
    if ($JoinRate -ge -39) { return 'epic' }
    return 'mythic'
}

function Get-AvailabilityTier([string]$Id, [string]$Rarity) {
    if ($Id -cin @('phantump', 'numel', 'wimpod')) { return 0 }
    if ($Rarity -ceq 'common') { return 0 }
    if ($Rarity -cin @('uncommon', 'rare')) { return 1 }
    return 2
}

$entries = [Collections.Generic.List[object]]::new()
foreach ($file in Get-ChildItem -LiteralPath $monsterRoot -Filter '*.json' -File) {
    $document = Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json
    if ($document.Version -cne $expectedGameVersion) {
        throw "Monster '$($file.BaseName)' targets unexpected version '$($document.Version)'."
    }
    $monster = $document.Object
    $form0 = if (@($monster.Forms).Count -gt 0) { $monster.Forms[0] } else { $null }
    $eligible = [bool]$monster.Released -and [int]$monster.IndexNum -gt 0 -and
        $null -ne $form0 -and [bool]$form0.Released -and
        -not [bool]$form0.Temporary -and
        $file.BaseName -cnotin @('missingno', 'none')
    if (-not $eligible) { continue }

    $id = $file.BaseName
    if ($id -cnotmatch '^[a-z0-9_]+$') {
        throw "Eligible monster has an invalid stable ID: '$id'."
    }
    $genderWeight = [int]$form0.GenderlessWeight + [int]$form0.MaleWeight +
        [int]$form0.FemaleWeight
    if ($genderWeight -le 0) {
        throw "Eligible monster '$id' has no PMDO-legal generated gender."
    }
    if (@($form0.LevelSkills | Where-Object { [int]$_.Level -le 10 }).Count -lt 1) {
        throw "Eligible monster '$id' has no regular skill available by level 10."
    }
    $joinRate = [int]$monster.JoinRate
    $rarity = Get-Rarity $joinRate
    $entries.Add([pscustomobject]@{
        Id = $id
        IndexNum = [int]$monster.IndexNum
        JoinRate = $joinRate
        Rarity = $rarity
        AvailabilityTier = Get-AvailabilityTier $id $rarity
        Recruitable = $id -cne 'celebi'
        Form = 0
        Skin = 'normal'
        Gender = 'unknown'
    })
}
$entries.Sort([Comparison[object]]{
    param($left, $right)
    [string]::CompareOrdinal([string]$left.Id, [string]$right.Id)
})
$entries = @($entries)

if ($entries.Count -ne 906) {
    throw "Expected exactly 906 eligible species, got $($entries.Count)."
}
for ($index = 1; $index -lt $entries.Count; $index++) {
    if ([string]::CompareOrdinal($entries[$index - 1].Id, $entries[$index].Id) -ge 0) {
        throw 'Generated species IDs are not unique and lexically sorted.'
    }
}

$rarityCounts = [ordered]@{}
foreach ($rarity in @('common', 'uncommon', 'rare', 'epic', 'mythic')) {
    $rarityCounts[$rarity] = @($entries | Where-Object Rarity -CEQ $rarity).Count
}
$expectedRarityCounts = [ordered]@{
    common = 221; uncommon = 129; rare = 24; epic = 384; mythic = 148
}
foreach ($rarity in $expectedRarityCounts.Keys) {
    if ($rarityCounts[$rarity] -ne $expectedRarityCounts[$rarity]) {
        throw "Rarity '$rarity' expected $($expectedRarityCounts[$rarity]), got $($rarityCounts[$rarity])."
    }
}

$availabilityCounts = [ordered]@{
    0 = @($entries | Where-Object { $_.Recruitable -and $_.AvailabilityTier -le 0 }).Count
    1 = @($entries | Where-Object { $_.Recruitable -and $_.AvailabilityTier -le 1 }).Count
    2 = @($entries | Where-Object { $_.Recruitable -and $_.AvailabilityTier -le 2 }).Count
}
if ($availabilityCounts[0] -ne 223 -or $availabilityCounts[1] -ne 374 -or
    $availabilityCounts[2] -ne 905) {
    throw "Unexpected campaign availability counts: $($availabilityCounts.Values -join '/')."
}
if (@($entries | Where-Object { -not $_.Recruitable }).Count -ne 1 -or
    @($entries | Where-Object { -not $_.Recruitable -and $_.Id -cne 'celebi' }).Count -ne 0) {
    throw 'Celebi must be the only structurally present but non-recruitable species.'
}

$canonical = ($entries | ForEach-Object {
    '{0}|{1}|{2}|{3}|{4}|{5}|{6}|{7}|{8}' -f
        $_.Id, $_.IndexNum, $_.JoinRate, $_.Rarity, $_.AvailabilityTier,
        $_.Recruitable, $_.Form, $_.Skin, $_.Gender
}) -join "`n"
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $catalogHash = ([BitConverter]::ToString(
        $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($canonical)))).Replace('-', '')
} finally {
    $sha.Dispose()
}

$lines = [Collections.Generic.List[string]]::new()
$lines.Add('-- Generated by tools/New-RecruitmentCatalog.ps1; do not edit by hand.')
$lines.Add('local Catalog = {')
$lines.Add('  SchemaVersion = 3,')
$lines.Add("  SourceGameVersion = '$expectedGameVersion',")
$lines.Add("  SourceDumpAssetCommit = '$expectedDumpAssetCommit',")
$lines.Add("  CanonicalSHA256 = '$catalogHash',")
$lines.Add('  Count = 906,')
$lines.Add('  RecruitableCount = 905,')
$lines.Add('  RarityCounts = { common = 221, uncommon = 129, rare = 24, epic = 384, mythic = 148 },')
$lines.Add('  AvailabilityCounts = { [0] = 223, [1] = 374, [2] = 905 },')
$lines.Add('  Entries = {')
foreach ($entry in $entries) {
    $recruitable = if ($entry.Recruitable) { 'true' } else { 'false' }
    $lines.Add(("    {{ Id = '{0}', IndexNum = {1}, JoinRate = {2}, Rarity = '{3}', AvailabilityTier = {4}, Recruitable = {5}, Form = 0, Skin = 'normal', Gender = 'unknown' }}," -f
        $entry.Id, $entry.IndexNum, $entry.JoinRate, $entry.Rarity, $entry.AvailabilityTier, $recruitable))
}
$lines.Add('  }')
$lines.Add('}')
$lines.Add('return Catalog')
$generated = ($lines -join "`n") + "`n"

$changed = $true
if (Test-Path -LiteralPath $output) {
    $current = [IO.File]::ReadAllText($output).Replace("`r`n", "`n")
    $changed = $current -cne $generated
}
if ($Check) {
    if ($changed) {
        throw "Recruitment catalog '$output' is missing or differs from pinned DumpAsset."
    }
} elseif ($changed) {
    $parent = Split-Path -Parent $output
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [IO.File]::WriteAllText($output, $generated, [Text.UTF8Encoding]::new($false))
}

[pscustomobject]@{
    Schema = 3
    Species = $entries.Count
    Common = $rarityCounts.common
    Uncommon = $rarityCounts.uncommon
    Rare = $rarityCounts.rare
    Epic = $rarityCounts.epic
    Mythic = $rarityCounts.mythic
    Tier0Available = $availabilityCounts[0]
    Tier1Available = $availabilityCounts[1]
    Tier2Available = $availabilityCounts[2]
    CanonicalSHA256 = $catalogHash
    Changed = $changed
    Output = $output
}
