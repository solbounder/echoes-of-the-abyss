[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RuntimeA,
    [Parameter(Mandatory)][string]$RuntimeB
)

$ErrorActionPreference = 'Stop'
$roots = @([IO.Path]::GetFullPath($RuntimeA), [IO.Path]::GetFullPath($RuntimeB))
$evidence = @()
foreach ($root in $roots) {
    $executable = Join-Path $root 'PMDC.exe'
    $attestationPath = Join-Path $root 'EOTA-runtime-attestation.json'
    if (-not (Test-Path -LiteralPath $executable -PathType Leaf) -or -not (Test-Path -LiteralPath $attestationPath -PathType Leaf)) { throw "Runtime evidence is incomplete: $root" }
    $attestation = Get-Content -LiteralPath $attestationPath -Raw | ConvertFrom-Json
    $hash = (Get-FileHash -LiteralPath $executable -Algorithm SHA256).Hash
    if ($attestation.executableSha256 -cne $hash -or -not $attestation.selfContained -or $attestation.sdkVersion -cne '8.0.422') { throw "Runtime does not match its attestation: $root" }
    if ($attestation.dependencyArchiveLockSha256 -cne '7BD25D4272EBE7E63AA3A9230C833C7C8C4E5505DD441F4B29BB3F66F717416E') { throw "NuGet archive graph lock is wrong: $root" }
    $packIds = @($attestation.runtimePacks | Sort-Object id | ForEach-Object { "$($_.id)/$($_.version)" })
    $expectedPackIds = @(
        'Microsoft.AspNetCore.App.Runtime.win-x64/8.0.28',
        'Microsoft.NETCore.App.Runtime.win-x64/8.0.28',
        'Microsoft.WindowsDesktop.App.Runtime.win-x64/8.0.28'
    )
    if (($packIds -join "`n") -cne ($expectedPackIds -join "`n")) { throw "Runtime pack pin is wrong: $root" }
    foreach ($package in @($attestation.packages)) {
        if ([string]::IsNullOrWhiteSpace([string]$package.nupkgSha512) -or [string]::IsNullOrWhiteSpace([string]$package.nupkgSha256) -or [string]::IsNullOrWhiteSpace([string]$package.nugetContentHash)) {
            throw "Runtime dependency lacks verified package hashes: $($package.idVersion)"
        }
    }
    if (@(Get-ChildItem -LiteralPath $root -File -Filter '*.pdb').Count -gt 0) { throw "Release runtime contains checkout-path-dependent PDB files: $root" }
    $evidence += [pscustomobject]@{
        Root = $root
        Hash = $hash
        Length = (Get-Item -LiteralPath $executable).Length
        DependencyIdentity = (@($attestation.runtimePacks, $attestation.packages) | ConvertTo-Json -Depth 8 -Compress)
    }
}
if ($evidence[0].Hash -cne $evidence[1].Hash -or $evidence[0].Length -ne $evidence[1].Length -or $evidence[0].DependencyIdentity -cne $evidence[1].DependencyIdentity) {
    throw 'Independent clean runtime builds are not byte/dependency identical.'
}

[pscustomobject]@{ Result = 'Pass'; SHA256 = $evidence[0].Hash; Bytes = $evidence[0].Length; CleanRoots = 2; PdbFiles = 0 }
