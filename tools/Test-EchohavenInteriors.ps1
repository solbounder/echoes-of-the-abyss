[CmdletBinding()]
param(
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repoRoot 'tests\Eota.GroundImportSmoke\Eota.GroundImportSmoke.csproj'
$groundRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Data\Ground'
$house = Join-Path $groundRoot 'eota_team_house.rsground'
$post = Join-Path $groundRoot 'eota_post_office.rsground'
$output = @(& $DotNet run --project $project --configuration Release -- `
    --validate-v9-interiors $house $post 2>&1)
if ($LASTEXITCODE -ne 0) {
    throw "Echohaven interior validation failed:`n$($output -join [Environment]::NewLine)"
}
$prefix = '[EOTA] v9_interior_validation_result='
$line = $output | Where-Object { $_.ToString().StartsWith($prefix) } |
    Select-Object -Last 1
if ($null -eq $line) { throw 'Echohaven interior validation omitted its result.' }
$result = $line.ToString().Substring($prefix.Length) | ConvertFrom-Json
if ($result.passed -ne $true -or $result.teamHouseObjects -ne 11 -or
    $result.teamHouseCharacters -ne 0 -or $result.pelipperObjects -ne 3 -or
    $result.pelipperCharacters -ne 2 -or $result.originsStoryEntities -ne 0) {
    throw 'Echohaven interior validation returned an invalid result.'
}
[pscustomobject]@{
    TeamHouseObjects = $result.teamHouseObjects
    PelipperObjects = $result.pelipperObjects
    PelipperCharacters = $result.pelipperCharacters
    OriginsStoryEntities = $result.originsStoryEntities
    Passed = $true
}
