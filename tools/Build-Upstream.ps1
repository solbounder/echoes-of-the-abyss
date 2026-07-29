[CmdletBinding()]
param(
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$DotNet = 'C:\src\pmd-eota\.dotnet\dotnet.exe',
    [string]$RuntimeFrameworkVersion = '8.0.28',
    [string]$NuGetPackagesRoot,
    [string]$SourceCommit = (& git -C (Split-Path -Parent $PSScriptRoot) rev-parse HEAD).Trim()
)

$ErrorActionPreference = 'Stop'

$requiredRuntimeFrameworkVersion = '8.0.28'
$requiredDependencyArchiveLockSha256 = '7BD25D4272EBE7E63AA3A9230C833C7C8C4E5505DD441F4B29BB3F66F717416E'
if ($RuntimeFrameworkVersion -cne $requiredRuntimeFrameworkVersion) {
    throw "Release builds require .NET runtime framework $requiredRuntimeFrameworkVersion."
}
if ([string]::IsNullOrWhiteSpace($NuGetPackagesRoot)) {
    $NuGetPackagesRoot = Join-Path (Split-Path -Parent ([IO.Path]::GetFullPath($RuntimeRoot))) 'nuget-packages'
}
$nugetPackages = [IO.Path]::GetFullPath($NuGetPackagesRoot)
if (Test-Path -LiteralPath $nugetPackages) {
    if (@(Get-ChildItem -LiteralPath $nugetPackages -Force).Count -gt 0) {
        throw "Release builds require a fresh, empty isolated NuGet cache: $nugetPackages"
    }
} else { New-Item -ItemType Directory -Path $nugetPackages | Out-Null }

$env:DOTNET_CLI_HOME = 'C:\src\pmd-eota\.dotnet-home'
$env:NUGET_PACKAGES = $nugetPackages
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'

$repoRoot = Split-Path -Parent $PSScriptRoot
$profilesPath = Join-Path $repoRoot 'patches\runtime-profiles.json'
$profiles = Get-Content -LiteralPath $profilesPath -Raw | ConvertFrom-Json
$profileNames = @($profiles.Profiles.PSObject.Properties.Name)
if ($profiles.SchemaVersion -ne 1 -or $profileNames.Count -ne 1 -or
    $profileNames[0] -cne 'Eota') {
    throw 'Runtime profile manifest must contain only the Eota product.'
}
$profile = $profiles.Profiles.Eota
$patchRelativeRoot = [string]$profile.PatchRoot
$patchDiskRoot = Join-Path $repoRoot $patchRelativeRoot.Replace('/', '\')
$ProductExecutable = [string]$profile.ProductExecutable
if ($patchRelativeRoot -cne 'patches/rogueessence' -or
    $ProductExecutable -cne 'PMDO-EOTA.exe' -or
    [string]$profile.Attestation -cne 'EOTA-runtime-attestation.json') {
    throw 'Eota runtime profile contains an unsafe product identity.'
}
& git -C $repoRoot cat-file -e "$SourceCommit`^{commit}"
if ($LASTEXITCODE -ne 0) { throw "Source commit does not exist: $SourceCommit" }
& git -C $repoRoot diff --quiet $SourceCommit -- patches/runtime-profiles.json
if ($LASTEXITCODE -ne 0) { throw 'Runtime profile manifest differs from the claimed source commit.' }
& git -C $repoRoot diff --quiet $SourceCommit -- $patchRelativeRoot
if ($LASTEXITCODE -ne 0) { throw 'Runtime patch worktree differs from the claimed source commit.' }
$commitPatchFiles = @(& git -c core.quotepath=false -C $repoRoot ls-tree -r --name-only $SourceCommit -- $patchRelativeRoot)
$worktreePatchFiles = @(Get-ChildItem -LiteralPath $patchDiskRoot -File | Sort-Object Name | ForEach-Object { $patchRelativeRoot + '/' + $_.Name })
if (($commitPatchFiles -join "`n") -cne ($worktreePatchFiles -join "`n")) { throw 'Runtime patch file list differs from the claimed source commit.' }
$vendorLicenseRelativeRoot = 'licenses/nuget-url-only'
& git -C $repoRoot diff --quiet $SourceCommit -- $vendorLicenseRelativeRoot
if ($LASTEXITCODE -ne 0) { throw 'Vendored NuGet licenses differ from the claimed source commit.' }
$vendorLicenseRoot = Join-Path $repoRoot 'licenses\nuget-url-only'
$vendorManifestPath = Join-Path $vendorLicenseRoot 'manifest.json'
$vendorManifest = Get-Content -LiteralPath $vendorManifestPath -Raw | ConvertFrom-Json
if ($vendorManifest.format -ne 1) { throw 'Unsupported vendored NuGet license manifest.' }
$vendorLicenses = @{}
foreach ($record in @($vendorManifest.licenses)) {
    $vendorFile = Join-Path $vendorLicenseRoot ([string]$record.file)
    if (-not (Test-Path -LiteralPath $vendorFile -PathType Leaf) -or
        (Get-FileHash -LiteralPath $vendorFile -Algorithm SHA256).Hash -cne [string]$record.sha256) {
        throw "Vendored NuGet license is missing or does not match its pinned hash: $($record.idVersion)"
    }
    $vendorLicenses[[string]$record.idVersion] = [pscustomobject]@{ Record = $record; File = $vendorFile }
}

& (Join-Path $PSScriptRoot 'Verify-Upstream.ps1') -UpstreamRoot $UpstreamRoot -PatchRoot $patchDiskRoot

if (-not (Test-Path -LiteralPath $DotNet)) {
    $DotNet = (Get-Command dotnet -ErrorAction Stop).Source
}

$sdkVersion = (& $DotNet --version).Trim()
if ($sdkVersion -ne '8.0.422') {
    throw "Expected .NET SDK 8.0.422, got $sdkVersion from '$DotNet'."
}

$project = Join-Path $UpstreamRoot 'PMDC\PMDC\PMDC.csproj'
$normalizedSourceRoot = [IO.Path]::GetFullPath($UpstreamRoot)
$deterministicProperties = @(
    '-p:ContinuousIntegrationBuild=true',
    '-p:Deterministic=true',
    '-p:DeterministicSourcePaths=true',
    '-p:DebugSymbols=false',
    '-p:DebugType=None',
    "-p:PathMap=$normalizedSourceRoot=/_/PMDODump"
)
if (Test-Path -LiteralPath $RuntimeRoot) {
    $existingRuntimeFiles = @(Get-ChildItem -LiteralPath $RuntimeRoot -Force)
    if ($existingRuntimeFiles.Count -gt 0) {
        throw "Release runtime output must be empty before publish: $RuntimeRoot"
    }
}
New-Item -ItemType Directory -Force -Path $RuntimeRoot | Out-Null

& $DotNet clean $project --configuration Release --runtime win-x64 `
    -p:RuntimeFrameworkVersion=$RuntimeFrameworkVersion @deterministicProperties --verbosity minimal
if ($LASTEXITCODE -ne 0) { throw 'dotnet clean failed.' }

& $DotNet restore $project --runtime win-x64 -p:RuntimeFrameworkVersion=$RuntimeFrameworkVersion @deterministicProperties --verbosity minimal
if ($LASTEXITCODE -ne 0) { throw 'dotnet restore failed.' }

& $DotNet publish $project --no-restore --configuration Release --runtime win-x64 --self-contained true `
    -p:RuntimeFrameworkVersion=$RuntimeFrameworkVersion -p:TargetLatestRuntimePatch=false `
    @deterministicProperties `
    --output $RuntimeRoot --verbosity minimal
if ($LASTEXITCODE -ne 0) { throw 'dotnet publish failed.' }

$executable = Join-Path $RuntimeRoot 'PMDC.exe'
if (-not (Test-Path -LiteralPath $executable)) {
    throw "Publish completed without '$executable'."
}
$productPath = Join-Path $RuntimeRoot $ProductExecutable
Copy-Item -LiteralPath $executable -Destination $productPath

$postVerification = & (Join-Path $PSScriptRoot 'Verify-Upstream.ps1') -UpstreamRoot $UpstreamRoot -PatchRoot $patchDiskRoot
$patchManifestPath = Join-Path $patchDiskRoot 'series.json'
$patchManifest = Get-Content -LiteralPath $patchManifestPath -Raw | ConvertFrom-Json
$assetsPath = Join-Path (Split-Path -Parent $project) 'obj\project.assets.json'
if (-not (Test-Path -LiteralPath $assetsPath -PathType Leaf)) {
    throw "NuGet restore manifest is missing: $assetsPath"
}
$assets = Get-Content -LiteralPath $assetsPath -Raw | ConvertFrom-Json
$nugetNoticeRoot = Join-Path $RuntimeRoot 'NUGET-NOTICES'
New-Item -ItemType Directory -Path $nugetNoticeRoot | Out-Null
$packages = @()
$verifiedNupkgs = @()
foreach ($library in @($assets.libraries.PSObject.Properties | Where-Object { $_.Value.type -eq 'package' } | Sort-Object Name)) {
    $identity = [string]$library.Name
    $identityParts = $identity -split '/', 2
    if ($identityParts.Count -ne 2) { throw "Invalid NuGet package identity: $identity" }
    $packageRoot = Join-Path $env:NUGET_PACKAGES (Join-Path $identityParts[0].ToLowerInvariant() $identityParts[1])
    $nupkg = Join-Path $packageRoot "$($identityParts[0].ToLowerInvariant()).$($identityParts[1]).nupkg"
    $nupkgSha512Path = "$nupkg.sha512"
    $nupkgMetadataPath = Join-Path $packageRoot '.nupkg.metadata'
    foreach ($packageEvidence in @($nupkg, $nupkgSha512Path, $nupkgMetadataPath)) {
        if (-not (Test-Path -LiteralPath $packageEvidence -PathType Leaf)) { throw "NuGet package evidence is missing: $packageEvidence" }
    }
    $sha512 = [Security.Cryptography.SHA512]::Create()
    try { $actualNupkgSha512 = [Convert]::ToBase64String($sha512.ComputeHash([IO.File]::ReadAllBytes($nupkg))) } finally { $sha512.Dispose() }
    $cachedNupkgSha512 = ([IO.File]::ReadAllText($nupkgSha512Path)).Trim()
    $assetsNupkgSha512 = [string]$library.Value.sha512
    $nupkgMetadata = Get-Content -LiteralPath $nupkgMetadataPath -Raw | ConvertFrom-Json
    if ($actualNupkgSha512 -cne $cachedNupkgSha512 -or [string]$nupkgMetadata.contentHash -cne $assetsNupkgSha512) {
        throw "NuGet package hash does not match the restored dependency lock: $identity"
    }
    $verifiedNupkgs += $nupkg
    $nuspec = Get-ChildItem -LiteralPath $packageRoot -File -Filter '*.nuspec' | Select-Object -First 1
    if ($null -eq $nuspec) { throw "NuGet package metadata is missing: $identity" }
    [xml]$nuspecXml = Get-Content -LiteralPath $nuspec.FullName -Raw
    $metadata = $nuspecXml.package.metadata
    $licenseExpression = if ($null -ne $metadata.license) { [string]$metadata.license.InnerText } else { '' }
    $licenseUrl = [string]$metadata.licenseUrl
    $noticeDirectoryName = ($identity -replace '[^A-Za-z0-9._-]+', '__')
    $noticeDirectory = Join-Path $nugetNoticeRoot $noticeDirectoryName
    New-Item -ItemType Directory -Path $noticeDirectory | Out-Null
    Copy-Item -LiteralPath $nuspec.FullName -Destination (Join-Path $noticeDirectory 'package.nuspec')
    $noticeRecords = @()
    foreach ($notice in @(Get-ChildItem -LiteralPath $packageRoot -Recurse -File | Where-Object { $_.Name -match '(?i)license|copying|third.party.notice|^notice' })) {
        if ($notice.Length -gt 5MB -or $notice.Extension -match '(?i)^\.(dll|exe|pdb|nupkg)$') { continue }
        $relative = $notice.FullName.Substring($packageRoot.Length).TrimStart('\', '/')
        $destination = Join-Path $noticeDirectory $relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        Copy-Item -LiteralPath $notice.FullName -Destination $destination
        $noticeRecords += $relative.Replace('\', '/')
    }
    $vendoredLicense = $null
    if ($noticeRecords.Count -eq 0 -and [string]::IsNullOrWhiteSpace($licenseExpression)) {
        if (-not $vendorLicenses.ContainsKey($identity)) {
            throw "NuGet package has no bundled license text or expression: $identity"
        }
        $vendor = $vendorLicenses[$identity]
        if ([string]$vendor.Record.licenseUrl -cne $licenseUrl) {
            throw "Vendored NuGet license URL does not match package metadata: $identity"
        }
        Copy-Item -LiteralPath $vendor.File -Destination (Join-Path $noticeDirectory 'VENDORED-LICENSE.txt')
        $noticeRecords += 'VENDORED-LICENSE.txt'
        $vendoredLicense = [ordered]@{
            source = [string]$vendor.Record.pinnedSource
            sha256 = [string]$vendor.Record.sha256
            file = 'VENDORED-LICENSE.txt'
        }
    }
    $noticeText = @(
        "Package: $identity",
        "Authors: $([string]$metadata.authors)",
        "Owners: $([string]$metadata.owners)",
        "Copyright: $([string]$metadata.copyright)",
        "License expression: $licenseExpression",
        "License URL: $licenseUrl",
        "Project URL: $([string]$metadata.projectUrl)",
        "Bundled notice files: $($noticeRecords -join ', ')"
    )
    if ($licenseExpression -like 'MIT*') {
        $noticeText += @(
            '', 'MIT License', '',
            'Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:', '',
            'The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.', '',
            'THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.'
        )
    }
    [IO.File]::WriteAllText((Join-Path $noticeDirectory 'NOTICE.txt'), (($noticeText -join "`r`n") + "`r`n"), [Text.UTF8Encoding]::new($false))
    $packages += [pscustomobject][ordered]@{
        idVersion = $identity
        nupkgSha512 = $actualNupkgSha512
        nupkgSha256 = (Get-FileHash -LiteralPath $nupkg -Algorithm SHA256).Hash
        nugetContentHash = $assetsNupkgSha512
        authors = [string]$metadata.authors
        copyright = [string]$metadata.copyright
        licenseExpression = $licenseExpression
        licenseUrl = $licenseUrl
        noticeFiles = @($noticeRecords)
        vendoredLicense = $vendoredLicense
    }
}
$downloadDependencies = @($assets.project.frameworks.'net8.0'.downloadDependencies | Sort-Object name)
if ($downloadDependencies.Count -ne 3) { throw 'Expected the three pinned self-contained .NET runtime packs.' }
$runtimePacks = @()
foreach ($dependency in $downloadDependencies) {
    if ([string]$dependency.version -cne "[$RuntimeFrameworkVersion, $RuntimeFrameworkVersion]") {
        throw "Runtime pack '$($dependency.name)' is not pinned to $RuntimeFrameworkVersion."
    }
    $packageId = ([string]$dependency.name).ToLowerInvariant()
    $packageRoot = Join-Path $env:NUGET_PACKAGES "$packageId\$RuntimeFrameworkVersion"
    $nupkg = Join-Path $packageRoot "$packageId.$RuntimeFrameworkVersion.nupkg"
    $nupkgSha512 = "$nupkg.sha512"
    foreach ($packageFile in @($nupkg, $nupkgSha512)) {
        if (-not (Test-Path -LiteralPath $packageFile -PathType Leaf)) { throw "Runtime pack evidence is missing: $packageFile" }
    }
    $runtimeSha512 = [Security.Cryptography.SHA512]::Create()
    try { $actualRuntimeNupkgSha512 = [Convert]::ToBase64String($runtimeSha512.ComputeHash([IO.File]::ReadAllBytes($nupkg))) } finally { $runtimeSha512.Dispose() }
    $cachedRuntimeNupkgSha512 = ([IO.File]::ReadAllText($nupkgSha512)).Trim()
    if ($actualRuntimeNupkgSha512 -cne $cachedRuntimeNupkgSha512) {
        throw "Runtime pack hash does not match its restored NuGet digest: $($dependency.name)"
    }
    $verifiedNupkgs += $nupkg
    $noticePrefix = 'RUNTIME-PACK-' + (([string]$dependency.name).ToUpperInvariant() -replace '[^A-Z0-9]+', '-')
    foreach ($notice in @(Get-ChildItem -LiteralPath $packageRoot -File | Where-Object { $_.Name -match '(?i)LICENSE|THIRD.PARTY.NOTICES' })) {
        $noticeType = if ($notice.Name -match '(?i)LICENSE') { 'LICENSE.txt' } else { 'ThirdPartyNotices.txt' }
        Copy-Item -LiteralPath $notice.FullName -Destination (Join-Path $RuntimeRoot "$noticePrefix-$noticeType")
    }
    $runtimePacks += [pscustomobject][ordered]@{
        id = [string]$dependency.name
        version = $RuntimeFrameworkVersion
        nupkgSha256 = (Get-FileHash -LiteralPath $nupkg -Algorithm SHA256).Hash
        nugetSha512 = $actualRuntimeNupkgSha512
    }
}
& $DotNet nuget verify --all --verbosity quiet @verifiedNupkgs | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'NuGet package signature verification failed.' }
$dependencyLockLines = @("sdk|$sdkVersion", "runtime-framework|$RuntimeFrameworkVersion")
foreach ($package in @($packages | Sort-Object idVersion)) {
    $dependencyLockLines += "package|$($package.idVersion)|$($package.nupkgSha512)|$($package.nupkgSha256)|$($package.nugetContentHash)"
}
foreach ($runtimePack in @($runtimePacks | Sort-Object id)) {
    $dependencyLockLines += "runtime-pack|$($runtimePack.id)|$($runtimePack.version)|$($runtimePack.nugetSha512)|$($runtimePack.nupkgSha256)"
}
$dependencyLockBytes = [Text.UTF8Encoding]::new($false).GetBytes(($dependencyLockLines -join "`n") + "`n")
$dependencyLockSha = [Security.Cryptography.SHA256]::Create()
try { $dependencyArchiveLockSha256 = ([BitConverter]::ToString($dependencyLockSha.ComputeHash($dependencyLockBytes))).Replace('-', '') } finally { $dependencyLockSha.Dispose() }
if ($dependencyArchiveLockSha256 -cne $requiredDependencyArchiveLockSha256) {
    throw "Restored NuGet archive graph does not match the source-controlled release lock: $dependencyArchiveLockSha256"
}
$dotnetRoot = Split-Path -Parent $DotNet
$dotnetLicense = Join-Path $dotnetRoot 'LICENSE.txt'
$dotnetNotices = Join-Path $dotnetRoot 'ThirdPartyNotices.txt'
foreach ($notice in @($dotnetLicense, $dotnetNotices)) {
    if (-not (Test-Path -LiteralPath $notice -PathType Leaf)) {
        throw "Required .NET redistribution notice is missing: $notice"
    }
}
$attestationName = [string]$profile.Attestation
$attestationPath = Join-Path $RuntimeRoot $attestationName
$attestation = [ordered]@{
    format = 1
    sourceCommit = $SourceCommit
    targetRuntime = 'win-x64'
    selfContained = $true
    sdkVersion = $sdkVersion
    dependencyArchiveLockSha256 = $dependencyArchiveLockSha256
    runtimePacks = $runtimePacks
    patchSeries = 'Eota'
    executable = $ProductExecutable
    executableSha256 = (Get-FileHash -LiteralPath $productPath -Algorithm SHA256).Hash
    patchManifestSha256 = (Get-FileHash -LiteralPath $patchManifestPath -Algorithm SHA256).Hash
    runtimeProfileManifestSha256 = (Get-FileHash -LiteralPath $profilesPath -Algorithm SHA256).Hash
    rogueEssenceHead = [string]$patchManifest.ExpectedHead
    rogueEssenceTree = [string]$patchManifest.ExpectedTree
    upstreamRootCommit = (& git -C $UpstreamRoot rev-parse HEAD).Trim()
    packages = $packages
} | ConvertTo-Json -Depth 6
[IO.File]::WriteAllText($attestationPath, ($attestation + "`n"), [Text.UTF8Encoding]::new($false))
Copy-Item -LiteralPath $dotnetLicense -Destination (Join-Path $RuntimeRoot 'DOTNET-LICENSE.txt')
Copy-Item -LiteralPath $dotnetNotices -Destination (Join-Path $RuntimeRoot 'DOTNET-ThirdPartyNotices.txt')

[pscustomobject]@{
    Sdk = $sdkVersion
    Project = $project
    Runtime = $RuntimeRoot
    Executable = $productPath
    RuntimePacks = $runtimePacks.Count
    Attestation = $attestationPath
    PostVerified = [bool]$postVerification.Verified
}
