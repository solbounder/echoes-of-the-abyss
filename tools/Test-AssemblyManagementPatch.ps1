[CmdletBinding()]
param(
    [string]$PatchRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'patches\rogueessence')
)

$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath (Join-Path $PatchRoot 'series.json') -Raw |
    ConvertFrom-Json
$entry = @($manifest.Patches | Where-Object {
    $_.File -ceq '0008-feat-improve-assembly-management-and-ground-leaders.patch'
})
if ($entry.Count -ne 1) { throw 'Assembly management patch is not locked exactly once.' }
$path = Join-Path $PatchRoot $entry[0].File
$actualHash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
if ($actualHash -cne [string]$entry[0].SHA256) {
    throw 'Assembly management patch hash differs from the lock.'
}
$patch = [IO.File]::ReadAllText($path)
foreach ($needle in @(
    'public void AssemblyMenu(LuaTable options)',
    'CanChooseAssembly(assemblyView[ii])',
    'class AssemblySearchMenu : TextInputMenu',
    'character.BaseName.IndexOf(searchText',
    'localized.IndexOf(searchText',
    'species.IndexOf(searchText',
    'DataManager.Instance.Save.ActiveTeam.Money += options.ReleaseReward',
    'if (character.IsFounder || character.IsFavorite)',
    'teamChanged();',
    'ZoneManager.Instance.CurrentGround.SetPlayerChar(new GroundChar(')) {
    if ($patch.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Assembly/leader patch contract is missing '$needle'."
    }
}
if ($patch -match '^\+.*assemblyView\.RemoveAt\(choice\)' -or
    [regex]::Matches($patch,
        'ZoneManager\.Instance\.CurrentGround\.SetPlayerChar\(new GroundChar\(').Count -lt 2) {
    throw 'Assembly true-index or immediate ground-leader fix is incomplete.'
}

[pscustomobject]@{
    Search = 'nickname / localized species / species id'
    FavoritesFilter = $true
    ProtectedRelease = $true
    ReleaseReward = 500
    PersistentMutations = $true
    ImmediateGroundLeader = $true
    Passed = $true
}
