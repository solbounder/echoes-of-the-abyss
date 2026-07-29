[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$RuntimeExecutable,
    [string]$RuntimeAttestation = (Join-Path (Split-Path -Parent $RuntimeExecutable) 'EOTA-runtime-attestation.json'),
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$SourceCommit = (& git -C (Split-Path -Parent $PSScriptRoot) rev-parse HEAD).Trim(),
    [string]$OutputDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts\release'),
    [datetime]$ZipTimestamp = [datetime]'1980-01-01T00:00:00Z'
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$repoRoot = Split-Path -Parent $PSScriptRoot
$questRoot = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'
$runtime = [IO.Path]::GetFullPath($RuntimeExecutable)
$attestationPath = [IO.Path]::GetFullPath($RuntimeAttestation)
$runtimeRoot = Split-Path -Parent $runtime
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
$output = [IO.Path]::GetFullPath($OutputDirectory)
if ([IO.Path]::GetFileName($runtime) -cne 'PMDO-EOTA.exe') {
    throw 'EOTA packages require the profile-bound PMDO-EOTA.exe runtime.'
}
if (-not (Test-Path -LiteralPath $runtime -PathType Leaf)) { throw "Runtime executable does not exist: $runtime" }
if (-not (Test-Path -LiteralPath $attestationPath -PathType Leaf)) { throw "Runtime attestation does not exist: $attestationPath" }
if (-not (Test-Path -LiteralPath (Join-Path $questRoot 'Mod.xml') -PathType Leaf)) { throw "Quest root is invalid: $questRoot" }
& git -C $repoRoot cat-file -e "$SourceCommit`^{commit}"
if ($LASTEXITCODE -ne 0) { throw "Source commit does not exist: $SourceCommit" }
& (Join-Path $PSScriptRoot 'Verify-Upstream.ps1') -UpstreamRoot $upstream | Out-Null

$runtimeLicenseRoot = Join-Path $upstream 'DumpAsset\Licenses'
$pmdoLicense = Join-Path $upstream 'LICENSE'
$pmdcLicense = Join-Path $upstream 'PMDC\LICENSE'
$rogueSourceRoot = Join-Path $upstream 'PMDC\RogueEssence'
$dotnetLicense = Join-Path $runtimeRoot 'DOTNET-LICENSE.txt'
$dotnetNotices = Join-Path $runtimeRoot 'DOTNET-ThirdPartyNotices.txt'
$nugetNoticeRoot = Join-Path $runtimeRoot 'NUGET-NOTICES'
foreach ($required in @($runtimeLicenseRoot, $pmdoLicense, $pmdcLicense, $dotnetLicense, $dotnetNotices, $nugetNoticeRoot)) {
    if (-not (Test-Path -LiteralPath $required)) { throw "Required runtime license or notice is missing: $required" }
}

$patchManifestPath = Join-Path $repoRoot 'patches\rogueessence\series.json'
$profilesPath = Join-Path $repoRoot 'patches\runtime-profiles.json'
$patchManifest = Get-Content -LiteralPath $patchManifestPath -Raw | ConvertFrom-Json
$attestation = Get-Content -LiteralPath $attestationPath -Raw | ConvertFrom-Json
$runtimeHash = (Get-FileHash -LiteralPath $runtime -Algorithm SHA256).Hash
if ($attestation.format -ne 1 -or -not $attestation.selfContained -or
    $attestation.targetRuntime -cne 'win-x64' -or
    $attestation.sdkVersion -cne '8.0.422' -or
    $attestation.dependencyArchiveLockSha256 -cne '7BD25D4272EBE7E63AA3A9230C833C7C8C4E5505DD441F4B29BB3F66F717416E' -or
    $attestation.patchSeries -cne 'Eota' -or
    $attestation.executable -cne 'PMDO-EOTA.exe' -or
    $attestation.executableSha256 -cne $runtimeHash -or
    $attestation.sourceCommit -cne $SourceCommit -or
    $attestation.rogueEssenceHead -cne [string]$patchManifest.ExpectedHead -or
    $attestation.rogueEssenceTree -cne [string]$patchManifest.ExpectedTree -or
    $attestation.patchManifestSha256 -cne (Get-FileHash -LiteralPath $patchManifestPath -Algorithm SHA256).Hash -or
    $attestation.runtimeProfileManifestSha256 -cne (Get-FileHash -LiteralPath $profilesPath -Algorithm SHA256).Hash) {
    throw 'Runtime executable does not match the clean, pinned EOTA release attestation.'
}
$expectedRuntimePacks = @(
    'Microsoft.AspNetCore.App.Runtime.win-x64',
    'Microsoft.NETCore.App.Runtime.win-x64',
    'Microsoft.WindowsDesktop.App.Runtime.win-x64'
)
$actualRuntimePacks = @($attestation.runtimePacks | Sort-Object id)
if ($actualRuntimePacks.Count -ne $expectedRuntimePacks.Count) { throw 'Runtime attestation has an unexpected runtime-pack set.' }
for ($index = 0; $index -lt $expectedRuntimePacks.Count; $index++) {
    if ([string]$actualRuntimePacks[$index].id -cne $expectedRuntimePacks[$index] -or
        [string]$actualRuntimePacks[$index].version -cne '8.0.28' -or
        [string]::IsNullOrWhiteSpace([string]$actualRuntimePacks[$index].nupkgSha256) -or
        [string]::IsNullOrWhiteSpace([string]$actualRuntimePacks[$index].nugetSha512)) {
        throw 'Runtime attestation is not pinned to the required .NET 8.0.28 runtime packs.'
    }
}
foreach ($package in @($attestation.packages)) {
    if ([string]::IsNullOrWhiteSpace([string]$package.nupkgSha512) -or
        [string]::IsNullOrWhiteSpace([string]$package.nupkgSha256) -or
        [string]::IsNullOrWhiteSpace([string]$package.nugetContentHash)) {
        throw "Runtime dependency lacks verified package hashes: $($package.idVersion)"
    }
}

[xml]$mod = Get-Content -LiteralPath (Join-Path $questRoot 'Mod.xml') -Raw
$version = [string]$mod.Header.Version
if ([string]::IsNullOrWhiteSpace($version)) { throw 'Quest Mod.xml has no Version.' }
if ([string]$mod.Header.Author -cne 'solbounder') {
    throw 'Quest Mod.xml must use the pseudonymous public release author.'
}
$timestamp = $ZipTimestamp.ToUniversalTime()
if ($timestamp.Year -lt 1980) { throw 'ZIP timestamps must be 1980 or later.' }

$forbiddenParts = @('SAVE', 'REPLAY', 'RESCUE', 'LOG', 'Screenshots', 'SCREENSHOT', 'artifacts', 'bin', 'obj', '.git', '.vs')
$forbiddenExtensions = @('.dll', '.exe', '.pdb', '.rssv', '.rsqs', '.rgrs', '.dmp')
function Get-OrdinalSorted([object[]]$Items, [scriptblock]$Selector) {
    $copy = @($Items)
    [Array]::Sort($copy, [Collections.Generic.Comparer[object]]::Create(
        [Comparison[object]]{ param($left, $right) [StringComparer]::Ordinal.Compare((& $Selector $left), (& $Selector $right)) }))
    return $copy
}
function Get-SafeQuestFiles {
    $result = @()
    foreach ($file in @(Get-ChildItem -LiteralPath $questRoot -Recurse -File)) {
        $relative = $file.FullName.Substring($questRoot.Length).TrimStart('\', '/').Replace('\', '/')
        if ((@($relative -split '[\\/]' | Where-Object { $forbiddenParts -contains $_ }).Count -gt 0) -or
            ($forbiddenExtensions -contains $file.Extension.ToLowerInvariant())) { throw "Refusing to release forbidden Quest file: $relative" }
        $result += [pscustomobject]@{ Source = $file.FullName; Relative = $relative }
    }
    return @(Get-OrdinalSorted $result { param($item) [string]$item.Relative })
}
function New-DeterministicZip([string]$Path, [object[]]$Entries) {
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Force }
    $stream = [IO.File]::Open($Path, [IO.FileMode]::CreateNew)
    try {
        $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create, $false)
        try {
            foreach ($item in @(Get-OrdinalSorted $Entries { param($entry) [string]$entry.Path })) {
                $entry = $archive.CreateEntry($item.Path, [IO.Compression.CompressionLevel]::Optimal)
                $entry.LastWriteTime = [DateTimeOffset]$timestamp
                $entryStream = $entry.Open()
                try {
                    if ($null -ne $item.Bytes) { $entryStream.Write($item.Bytes, 0, $item.Bytes.Length) }
                    else {
                        $input = [IO.File]::OpenRead($item.Source)
                        try { $input.CopyTo($entryStream) } finally { $input.Dispose() }
                    }
                } finally { $entryStream.Dispose() }
            }
        } finally { $archive.Dispose() }
    } finally { $stream.Dispose() }
}
function Get-EntryBytes([object]$Entry) {
    if ($null -ne $Entry.Bytes) { return [byte[]]$Entry.Bytes }
    return [IO.File]::ReadAllBytes([string]$Entry.Source)
}
function Get-BytesSha256([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace('-', '') } finally { $sha.Dispose() }
}

$questFiles = @(Get-SafeQuestFiles)
$commitQuestPaths = @(& git -c core.quotepath=false -C $repoRoot ls-tree -r --name-only $SourceCommit -- quest/Echoes_of_the_Abyss | ForEach-Object { $_.Substring('quest/Echoes_of_the_Abyss/'.Length) })
$worktreeQuestPaths = @($questFiles | ForEach-Object { $_.Relative })
if (($commitQuestPaths -join "`n") -cne ($worktreeQuestPaths -join "`n")) { throw 'Quest worktree file list differs from the claimed source commit.' }
& git -C $repoRoot diff --quiet $SourceCommit -- quest/Echoes_of_the_Abyss
if ($LASTEXITCODE -ne 0) { throw 'Quest worktree content differs from the claimed source commit.' }
$questTree = (& git -C $repoRoot rev-parse "$SourceCommit`:quest/Echoes_of_the_Abyss").Trim()
$questEntries = @($questFiles | ForEach-Object { [pscustomobject]@{ Path = "Echoes_of_the_Abyss/$($_.Relative)"; Source = $_.Source; Bytes = $null } })
New-Item -ItemType Directory -Force -Path $output | Out-Null
$questZip = Join-Path $output "Echoes-of-the-Abyss-$version-quest-source.zip"
New-DeterministicZip $questZip $questEntries
$questHash = (Get-FileHash -LiteralPath $questZip -Algorithm SHA256).Hash

$launcher = @'
@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0EOTA-VerifyAndLaunch.ps1"
if errorlevel 1 pause
exit /b %errorlevel%
'@ -replace "`n", "`r`n"
$verifier = @'
$ErrorActionPreference = 'Stop'
try {
    $root = [IO.Path]::GetFullPath($PSScriptRoot)
    $manifestPath = Join-Path $root 'release-manifest.json'
    $officialExe = Join-Path $root 'PMDO.exe'
    foreach ($required in @($manifestPath, $officialExe, (Join-Path $root 'Base\PathParams.xml'))) {
        if (-not (Test-Path -LiteralPath $required)) { throw "PMDO 0.8.12 installation is incomplete: $required" }
    }
    if ((Get-FileHash -LiteralPath $officialExe -Algorithm SHA256).Hash -cne '__PMDO_SHA__') {
        throw 'PMDO.exe is not the official Windows x64 executable from PMDO 0.8.12.'
    }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    if ($manifest.format -ne 2 -or $manifest.runtimeContract -ne 3) { throw 'The EOTA release manifest is incompatible.' }
    $questPrefix = 'MODS/Echoes_of_the_Abyss/'
    $expectedQuest = @{}
    foreach ($entry in @($manifest.files | Where-Object { $_.path.StartsWith($questPrefix, [StringComparison]::Ordinal) })) {
        $expectedQuest[$entry.path.Substring($questPrefix.Length).Replace('/', '\')] = $true
    }
    $questRoot = Join-Path $root 'MODS\Echoes_of_the_Abyss'
    if (Test-Path -LiteralPath $questRoot) {
        foreach ($item in @(Get-ChildItem -LiteralPath $questRoot -Recurse -Force)) {
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { Remove-Item -LiteralPath $item.FullName -Force -Recurse; continue }
            if (-not $item.PSIsContainer) {
                $relative = $item.FullName.Substring($questRoot.Length).TrimStart('\')
                if (-not $expectedQuest.ContainsKey($relative)) { Remove-Item -LiteralPath $item.FullName -Force }
            }
        }
    }
    foreach ($entry in @($manifest.files)) {
        $path = Join-Path $root ([string]$entry.path).Replace('/', '\')
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "EOTA file is missing: $($entry.path)" }
        $file = Get-Item -LiteralPath $path
        if ($file.Length -ne [long]$entry.size -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -cne [string]$entry.sha256) {
            throw "EOTA file is damaged or from another version: $($entry.path)"
        }
    }
    $runtime = Join-Path $root 'PMDO-EOTA.exe'
    $appDataRoot = $root.TrimEnd('\', '/') + '/'
    Start-Process -FilePath $runtime -WorkingDirectory $root -ArgumentList @('-appdata', ('"' + $appDataRoot + '"'), '-quest', 'Echoes_of_the_Abyss')
} catch {
    Write-Host ''
    Write-Host ('Echoes of the Abyss could not start: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
}
'@
$verifier = $verifier.Replace('__PMDO_SHA__', 'BE28B5D0636B49A2BCC55BF3BA461AD3BEC76D35FB9CDD1318F68E98697AA794') -replace "`n", "`r`n"
$readme = @"
Echoes of the Abyss $version - Public Playtest

DEUTSCH
Voraussetzung: offizielle PMDO-Version 0.8.12 fuer Windows x64.
1. Dieses Archiv direkt in den Ordner entpacken, in dem PMDO.exe liegt.
2. "Play Echoes of the Abyss.cmd" starten.
Der Starter prueft Version und Dateien, entfernt nur veraltete Dateien aus
MODS\Echoes_of_the_Abyss und startet die mitgelieferte EOTA-Laufzeit.
PMDO.exe, offizielle Assets, andere Mods und Spielstaende werden nie ersetzt.

ENGLISH
Requires the official PMDO 0.8.12 release for Windows x64.
1. Extract this archive directly into the folder that contains PMDO.exe.
2. Run "Play Echoes of the Abyss.cmd".
The launcher verifies the version and files, removes stale files only from
MODS\Echoes_of_the_Abyss, and starts the bundled EOTA runtime.
PMDO.exe, official assets, other mods, and saves are never replaced.

The separately published quest-source ZIP is for inspection and manual installs;
the Windows overlay ZIP is the recommended player download.
"@ -replace "`n", "`r`n"

$overlayEntries = @(
    [pscustomobject]@{ Path = 'PMDO-EOTA.exe'; Source = $runtime; Bytes = $null },
    [pscustomobject]@{ Path = 'Play Echoes of the Abyss.cmd'; Source = $null; Bytes = [Text.Encoding]::ASCII.GetBytes($launcher) },
    [pscustomobject]@{ Path = 'EOTA-VerifyAndLaunch.ps1'; Source = $null; Bytes = [Text.Encoding]::UTF8.GetBytes($verifier) },
    [pscustomobject]@{ Path = 'EOTA-README.txt'; Source = $null; Bytes = [Text.Encoding]::UTF8.GetBytes($readme) },
    [pscustomobject]@{ Path = 'EOTA-Licenses/Runtime/EOTA-runtime-attestation.json'; Source = $attestationPath; Bytes = $null },
    [pscustomobject]@{ Path = 'EOTA-Licenses/Runtime/DOTNET-LICENSE.txt'; Source = $dotnetLicense; Bytes = $null },
    [pscustomobject]@{ Path = 'EOTA-Licenses/Runtime/DOTNET-ThirdPartyNotices.txt'; Source = $dotnetNotices; Bytes = $null },
    [pscustomobject]@{ Path = 'EOTA-Licenses/Runtime/PMDODump.LICENSE'; Source = $pmdoLicense; Bytes = $null },
    [pscustomobject]@{ Path = 'EOTA-Licenses/Runtime/PMDC.LICENSE'; Source = $pmdcLicense; Bytes = $null }
)
foreach ($notice in @(Get-ChildItem -LiteralPath $runtimeRoot -File -Filter 'RUNTIME-PACK-*')) {
    $overlayEntries += [pscustomobject]@{ Path = "EOTA-Licenses/Runtime/$($notice.Name)"; Source = $notice.FullName; Bytes = $null }
}
foreach ($notice in @(Get-ChildItem -LiteralPath $nugetNoticeRoot -Recurse -File)) {
    $relative = $notice.FullName.Substring($nugetNoticeRoot.Length).TrimStart('\', '/').Replace('\', '/')
    $overlayEntries += [pscustomobject]@{ Path = "EOTA-Licenses/Runtime/NuGet/$relative"; Source = $notice.FullName; Bytes = $null }
}
foreach ($file in $questFiles) { $overlayEntries += [pscustomobject]@{ Path = "MODS/Echoes_of_the_Abyss/$($file.Relative)"; Source = $file.Source; Bytes = $null } }
foreach ($file in @(Get-ChildItem -LiteralPath (Join-Path $repoRoot 'sidebar') -Recurse -File)) {
    $relative = $file.FullName.Substring((Join-Path $repoRoot 'sidebar').Length).TrimStart('\', '/').Replace('\', '/')
    $overlayEntries += [pscustomobject]@{ Path = "Sidebar/$relative"; Source = $file.FullName; Bytes = $null }
}
foreach ($license in @('PMDO-Origins-LICENSE.txt', 'PMDO-Origins-README.txt')) {
    $overlayEntries += [pscustomobject]@{ Path = "EOTA-Licenses/Quest/$license"; Source = (Join-Path $questRoot "Licenses/$license"); Bytes = $null }
}
$overlayEntries += [pscustomobject]@{ Path = 'EOTA-Licenses/Quest/ATTRIBUTION.md'; Source = (Join-Path $questRoot 'ATTRIBUTION.md'); Bytes = $null }
foreach ($license in @(Get-ChildItem -LiteralPath $runtimeLicenseRoot -File)) {
    $overlayEntries += [pscustomobject]@{ Path = "EOTA-Licenses/Runtime/$($license.Name)"; Source = $license.FullName; Bytes = $null }
}
$sourceLicensePaths = @(
    'LICENSE', 'FNA\lib\FAudio\LICENSE', 'FNA\lib\FAudio\csharp\LICENSE',
    'FNA\lib\FNA3D\LICENSE', 'FNA\lib\FNA3D\MojoShader\LICENSE.txt',
    'FNA\lib\FNA3D\Vulkan-Headers\LICENSE.txt', 'FNA\lib\SDL2-CS\LICENSE',
    'FNA\lib\Theorafile\csharp\LICENSE', 'FNA\lib\Theorafile\licenses\LICENSE',
    'FNA\licenses\LICENSE', 'FNA\src\Graphics\Effect\StockEffects\LICENSE',
    'NLua\LICENSE', 'NLua\KeraLua\LICENSE', 'RogueElements\LICENSE'
)
foreach ($relative in $sourceLicensePaths) {
    $license = Join-Path $rogueSourceRoot $relative
    if (-not (Test-Path -LiteralPath $license -PathType Leaf)) { throw "Pinned source dependency license is missing: $license" }
    $overlayEntries += [pscustomobject]@{ Path = "EOTA-Licenses/Runtime/Source/$($relative.Replace('\', '/'))"; Source = $license; Bytes = $null }
}

$fileRecords = @()
foreach ($entry in @(Get-OrdinalSorted $overlayEntries { param($item) [string]$item.Path })) {
    $bytes = Get-EntryBytes $entry
    $fileRecords += [ordered]@{ path = [string]$entry.Path; size = [long]$bytes.Length; sha256 = (Get-BytesSha256 $bytes) }
}
$manifestObject = [ordered]@{
    format = 2
    version = $version
    publicTag = "v$version"
    sourceCommit = $SourceCommit
    questTree = $questTree
    questNamespace = 'echoes_of_the_abyss'
    gameVersion = [string]$mod.Header.GameVersion
    officialPmdoExecutableSha256 = 'BE28B5D0636B49A2BCC55BF3BA461AD3BEC76D35FB9CDD1318F68E98697AA794'
    runtimeContract = 3
    runtimePatchHead = [string]$patchManifest.ExpectedHead
    runtimeExecutable = 'PMDO-EOTA.exe'
    runtimeSha256 = $runtimeHash
    runtimePacks = @($attestation.runtimePacks)
    questPackage = [IO.Path]::GetFileName($questZip)
    questPackageSha256 = $questHash
    packagerPowerShell = "$($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"
    files = $fileRecords
}
$manifestJson = $manifestObject | ConvertTo-Json -Depth 8 -Compress
$overlayEntries += [pscustomobject]@{ Path = 'release-manifest.json'; Source = $null; Bytes = [Text.Encoding]::UTF8.GetBytes($manifestJson + "`n") }

$overlayZip = Join-Path $output "Echoes-of-the-Abyss-$version-PMDO-0.8.12-windows-x64.zip"
New-DeterministicZip $overlayZip $overlayEntries

$sums = @((Get-FileHash -Algorithm SHA256 -LiteralPath $questZip), (Get-FileHash -Algorithm SHA256 -LiteralPath $overlayZip)) |
    Sort-Object { [IO.Path]::GetFileName($_.Path) } | ForEach-Object { "$($_.Hash.ToLowerInvariant())  $([IO.Path]::GetFileName($_.Path))" }
[IO.File]::WriteAllText((Join-Path $output 'SHA256SUMS.txt'), (($sums -join "`n") + "`n"), [Text.UTF8Encoding]::new($false))

[pscustomobject]@{ Version = $version; QuestZip = $questZip; OverlayZip = $overlayZip; Checksums = (Join-Path $output 'SHA256SUMS.txt') }
