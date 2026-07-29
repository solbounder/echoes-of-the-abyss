[CmdletBinding()]
param([string]$ManifestPath)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if (!$ManifestPath) { $ManifestPath = Join-Path $repoRoot 'assets\source\abyss-map\route.json' }

function Read-Json([string]$Path) {
    return [IO.File]::ReadAllText([IO.Path]::GetFullPath($Path), [Text.Encoding]::UTF8) | ConvertFrom-Json
}

$manifest = Read-Json $ManifestPath
$main = @($manifest.routes | Where-Object kind -eq 'main' | Sort-Object order)
$secret = @($manifest.routes | Where-Object kind -eq 'secret' | Sort-Object afterOrder, id)
if ($manifest.schemaVersion -ne 2 -or @($manifest.depths).Count -ne 7 -or
    $main.Count -ne 13 -or $secret.Count -ne 6) { throw 'Manifest schema or route counts failed.' }

$conceptPath = Join-Path $repoRoot ([string]$manifest.visualConcept.path)
if (!(Test-Path -LiteralPath $conceptPath -PathType Leaf) -or
    (Get-FileHash -Algorithm SHA256 -LiteralPath $conceptPath).Hash -cne
        [string]$manifest.visualConcept.sha256) {
    throw 'Approved one-sided Abyss concept is missing or changed.'
}
if (@($manifest.layout.mainX).Count -ne 13 -or
    [int]$manifest.layout.minimumLandColumns -lt 30 -or
    [int]$manifest.layout.maximumLandColumns -ge [int]$manifest.layout.mapWidth) {
    throw 'One-sided vertical Abyss layout contract failed.'
}

$expectedSecrets = @(
    @{ Id = 'eota_tiny_tunnel'; After = 3; Price = 5000; Challenge = $true },
    @{ Id = 'eota_fertile_valley'; After = 5; Price = 12500; Challenge = $false },
    @{ Id = 'eota_forsaken_desert'; After = 7; Price = 25000; Challenge = $false },
    @{ Id = 'eota_wayward_wetlands'; After = 9; Price = 45000; Challenge = $true },
    @{ Id = 'eota_geode_crevice'; After = 11; Price = 70000; Challenge = $true },
    @{ Id = 'eota_sleeping_caldera'; After = 12; Price = 100000; Challenge = $true }
)
for ($index = 0; $index -lt $expectedSecrets.Count; $index++) {
    $actual = $secret[$index]
    $expected = $expectedSecrets[$index]
    if ($actual.id -cne $expected.Id -or [int]$actual.afterOrder -ne $expected.After -or
        [int]$actual.price -ne $expected.Price -or (($null -ne $actual.rules) -ne $expected.Challenge) -or
        @($actual.rareExclusiveItems).Count -lt 1) {
        throw "Secret route contract mismatch at index $index."
    }
}
$exclusiveIds = @($secret | ForEach-Object { @($_.rareExclusiveItems) })
if (@($exclusiveIds | Sort-Object -Unique).Count -ne $exclusiveIds.Count -or
    @($exclusiveIds | Where-Object { $_ -notmatch '^xcl_family_[a-z0-9_]+$' }).Count -gt 0) {
    throw 'Secret-route rare exclusive item IDs must be valid and unique.'
}
$expectedSeedRoutes = @(
    'eota_treacherous_mountain', 'eota_relic_tower',
    'eota_moonlit_courtyard', 'eota_secret_garden',
    'eota_guildmaster_trail', 'eota_tiny_tunnel',
    'eota_wayward_wetlands', 'eota_geode_crevice',
    'eota_sleeping_caldera'
)
$actualSeedRoutes = @($manifest.routes | Where-Object {
    [int]$_.empowermentSeedFloorRatePerThousand -gt 0
} | ForEach-Object { [string]$_.id } | Sort-Object)
$seedRouteDiff = @(Compare-Object ($expectedSeedRoutes | Sort-Object) $actualSeedRoutes)
if ($seedRouteDiff.Count -gt 0 -or
    @($manifest.routes | Where-Object {
        $null -ne $_.empowermentSeedFloorRatePerThousand -and
        [int]$_.empowermentSeedFloorRatePerThousand -ne 1
    }).Count -gt 0) {
    throw 'Empowerment Seed route rates must be exactly 1/1000 on the approved nine routes.'
}

$testRoot = [IO.Path]::GetFullPath((Join-Path $repoRoot '.tmp\abyss-route-manifest-test'))
$allowedRoot = [IO.Path]::GetFullPath((Join-Path $repoRoot '.tmp')) + [IO.Path]::DirectorySeparatorChar
if (!$testRoot.StartsWith($allowedRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Unsafe test output path: $testRoot"
}
New-Item -ItemType Directory -Force -Path $testRoot | Out-Null
$mapA = Join-Path $testRoot 'a.rsground'
$mapB = Join-Path $testRoot 'b.rsground'
$catalogA = Join-Path $testRoot 'a.lua'
$catalogB = Join-Path $testRoot 'b.lua'
try {
    & (Join-Path $PSScriptRoot 'New-AbyssRoute.ps1') -ManifestPath $ManifestPath -OutputPath $mapA -CatalogPath $catalogA | Out-Null
    & (Join-Path $PSScriptRoot 'New-AbyssRoute.ps1') -ManifestPath $ManifestPath -OutputPath $mapB -CatalogPath $catalogB | Out-Null
    if ((Get-FileHash $mapA).Hash -cne (Get-FileHash $mapB).Hash -or
        (Get-FileHash $catalogA).Hash -cne (Get-FileHash $catalogB).Hash) {
        throw 'Abyss route generation is not deterministic.'
    }
    $ground = Read-Json $mapA
    $layers = @($ground.Object.Layers)
    if ([int]$ground.Object.TexSize -ne 3 -or $layers.Count -ne 20 -or
        @($layers[0].Tiles).Count -ne 42 -or @($layers[0].Tiles[0]).Count -ne 72 -or
        @($ground.Object.obstacles).Count -ne 126 -or @($ground.Object.obstacles[0]).Count -ne 216 -or
        @($ground.Object.Entities[0].Markers).Count -ne 2) { throw 'Generated GroundMap dimensions failed.' }
    if ($layers[0].Name -cne 'abyss_base') {
        throw 'Generated GroundMap has no approved Abyss concept base layer.'
    }
    for ($x = 0; $x -lt 42; $x++) {
        for ($y = 0; $y -lt 72; $y++) {
            $frame = $layers[0].Tiles[$x][$y].Layers[0].Frames[0]
            if ($frame.Sheet -cne 'EOTA_Abyss_Concept' -or
                [int]$frame.TexLoc.X -ne $x -or [int]$frame.TexLoc.Y -ne $y) {
                throw "Generated concept base tile drifted at $x,$y."
            }
        }
    }
    for ($index = 0; $index -lt $layers.Count; $index++) {
        if (@($layers[$index].Tiles).Count -ne 42 -or @($layers[$index].Tiles[0]).Count -ne 72) {
            throw "Ground layer $index has inconsistent dimensions."
        }
    }
    for ($index = 1; $index -lt $layers.Count; $index++) {
        $frames = @()
        foreach ($column in @($layers[$index].Tiles)) {
            foreach ($tile in @($column)) {
                foreach ($animation in @($tile.Layers)) {
                    $frames += @($animation.Frames)
                }
            }
        }
        if ($frames.Count -ne 1 -or $frames[0].Sheet -cne 'EOTA_Abyss_Marker') {
            throw "Generated route layer $index contains foreign tiles instead of one yellow marker."
        }
    }
    $catalogText = [IO.File]::ReadAllText($catalogA, [Text.Encoding]::UTF8)
    if ($catalogText -match 'Rules =\s*,' -or
        ([regex]::Matches($catalogText, "RouteKind = 'main'").Count -ne 13) -or
        ([regex]::Matches($catalogText, "RouteKind = 'secret'").Count -ne 6) -or
        ([regex]::Matches($catalogText, 'Challenge = true').Count -ne 4)) {
        throw 'Generated Lua catalog contract failed.'
    }
    [pscustomobject]@{
        Passed = $true
        Routes = 19
        Layers = 20
        MapSize = '42x72'
        Challenges = 4
        YellowMarkers = 19
        Concept = [string]$manifest.visualConcept.sha256
    }
}
finally {
    if (Test-Path -LiteralPath $testRoot) { Remove-Item -LiteralPath $testRoot -Recurse -Force }
}
