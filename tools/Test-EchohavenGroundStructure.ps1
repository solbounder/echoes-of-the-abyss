[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe',
    [string]$GroundPath = (Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground')
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
$source = Join-Path $upstream 'DumpAsset\Data\Ground\base_camp_2.rsground'
$ground = [IO.Path]::GetFullPath($GroundPath)
$project = Join-Path $repoRoot 'tests\Eota.GroundImportSmoke\Eota.GroundImportSmoke.csproj'

if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}
if ((& $DotNet --version).Trim() -cne '8.0.422') {
    throw "Test-EchohavenGroundStructure requires the pinned .NET SDK 8.0.422 from '$DotNet'."
}
if (-not (Test-Path -LiteralPath $source)) {
    throw "Pinned Origins Base Town source is missing at '$source'."
}
if (-not (Test-Path -LiteralPath $ground)) {
    throw "Canonical or editor-authored Echohaven ground is missing at '$ground'."
}

$env:DOTNET_CLI_HOME = 'C:\src\pmd-eota\.dotnet-home'
$env:NUGET_PACKAGES = 'C:\src\pmd-eota\.nuget\packages'
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'
$arguments = @(
    'run', '--project', $project, '--configuration', 'Release',
    '--', $source, $ground
)
$previousPreference = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$output = @(& $DotNet @arguments 2>&1)
$exitCode = $LASTEXITCODE
$ErrorActionPreference = $previousPreference
if ($exitCode -ne 0) {
    throw "Echohaven ground structure smoke failed:`n$($output -join [Environment]::NewLine)"
}

$marker = '[EOTA] ground_import_smoke_result='
$line = $output | Where-Object {
    $_.ToString().StartsWith($marker, [StringComparison]::Ordinal)
} | Select-Object -Last 1
if ($null -eq $line) {
    throw "Echohaven ground structure smoke omitted its result marker:`n$($output -join [Environment]::NewLine)"
}
$result = $line.ToString().Substring($marker.Length) | ConvertFrom-Json
if ($result.passed -ne $true -or
    $result.asset -cne 'eota_echohaven' -or
    $result.size -cne '138x96' -or $result.groundPixels -cne '1104x768' -or
    $result.visualLayers -lt 1 -or $result.decorations -lt 0 -or
    $result.groundObjects -lt 27 -or $result.actions -ne 20 -or
    $result.touchObjects -ne 3 -or $result.passiveObjects -lt 3 -or
    $result.requiredPassiveObjects -ne 2 -or
    $result.mapChars -ne 31 -or
    $result.spawners -ne 0 -or $result.markers -ne 3 -or
    $result.positiveFrameTimes -lt 1 -or
    $result.actorFootprint -cne '16x16' -or
    $result.collisionCell -cne '8x8' -or
    $result.visualNpcBlockers -ne 31 -or
    $result.entranceAnchor -notmatch '^\d+,\d+$' -or
    $result.reachableActorFootprints -lt 1000 -or
    $result.coveredCollisionCells -lt $result.reachableActorFootprints -or
    $result.minimumStationInteractionFootprints -lt 1 -or
    @($result.stationInteractionFootprints.psobject.Properties).Count -ne 20 -or
    @($result.stationInteractionFootprints.psobject.Properties | Where-Object Value -lt 1).Count -ne 0 -or
    @($result.expeditionExitApproaches.psobject.Properties | Where-Object Value -gt 0).Count -lt 1 -or
    $result.reachablePerimeterFootprints -ne 0) {
    throw 'Echohaven ground structure smoke returned an invalid result envelope.'
}

[pscustomobject]@{
    Asset = $result.asset
    SourceSHA256 = $result.sourceHash
    OutputSHA256 = $result.outputHash
    Size = $result.size
    GroundPixels = $result.groundPixels
    VisualLayers = $result.visualLayers
    Decorations = $result.decorations
    GroundObjects = $result.groundObjects
    Actions = $result.actions
    TouchObjects = $result.touchObjects
    PassiveObjects = $result.passiveObjects
    MapChars = $result.mapChars
    Spawners = $result.spawners
    Markers = $result.markers
    PositiveFrameTimes = $result.positiveFrameTimes
    ActorFootprint = $result.actorFootprint
    CollisionCell = $result.collisionCell
    VisualNpcBlockers = $result.visualNpcBlockers
    EntranceAnchor = $result.entranceAnchor
    ReachableActorFootprints = $result.reachableActorFootprints
    CoveredCollisionCells = $result.coveredCollisionCells
    MinimumStationInteractionFootprints = $result.minimumStationInteractionFootprints
    StationInteractionFootprints = $result.stationInteractionFootprints
    ExpeditionExitApproaches = $result.expeditionExitApproaches
    ReachablePerimeterFootprints = $result.reachablePerimeterFootprints
    Passed = $result.passed
}
