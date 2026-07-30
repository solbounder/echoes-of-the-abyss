[CmdletBinding()]
param(
    [string]$RuntimeExecutable = 'C:\src\pmd-eota\runtime\win-x64\PMDO-EOTA.exe',
    [string]$RuntimeAttestation = (Join-Path (Split-Path -Parent $RuntimeExecutable) 'EOTA-runtime-attestation.json'),
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$SourceCommit = (& git -C (Split-Path -Parent $PSScriptRoot) rev-parse HEAD).Trim()
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$repoRoot = Split-Path -Parent $PSScriptRoot
$newPackages = Join-Path $PSScriptRoot 'New-ReleasePackages.ps1'
$patchManifest = Get-Content -LiteralPath (
    Join-Path $repoRoot 'patches\rogueessence\series.json') -Raw |
    ConvertFrom-Json
if (-not (Test-Path -LiteralPath $RuntimeExecutable -PathType Leaf)) { throw "Runtime executable does not exist: $RuntimeExecutable" }
$temp = Join-Path ([IO.Path]::GetTempPath()) ("eota-release-test-" + [guid]::NewGuid())
try {
    $one = Join-Path $temp 'one'; $two = Join-Path $temp 'two'; $extract = Join-Path $temp 'extract'
    & $newPackages -RuntimeExecutable $RuntimeExecutable -RuntimeAttestation $RuntimeAttestation -UpstreamRoot $UpstreamRoot -SourceCommit $SourceCommit -OutputDirectory $one | Out-Null
    & $newPackages -RuntimeExecutable $RuntimeExecutable -RuntimeAttestation $RuntimeAttestation -UpstreamRoot $UpstreamRoot -SourceCommit $SourceCommit -OutputDirectory $two | Out-Null
    [xml]$mod = Get-Content -LiteralPath (Join-Path $repoRoot 'quest\Echoes_of_the_Abyss\Mod.xml') -Raw
    $version = [string]$mod.Header.Version
    $zipNames = @("Echoes-of-the-Abyss-$version-quest-source.zip", "Echoes-of-the-Abyss-$version-PMDO-0.8.12-windows-x64.zip")
    foreach ($name in $zipNames) {
        if ((Get-FileHash -LiteralPath (Join-Path $one $name) -Algorithm SHA256).Hash -cne (Get-FileHash -LiteralPath (Join-Path $two $name) -Algorithm SHA256).Hash) { throw "Package is not deterministic: $name" }
    }
    foreach ($name in $zipNames) {
        $archive = [IO.Compression.ZipFile]::OpenRead((Join-Path $one $name))
        try {
            $names = @($archive.Entries | ForEach-Object { $_.FullName })
            $ordinalNames = @($names | Sort-Object)
            for ($index = 1; $index -lt $names.Count; $index++) {
                if ([StringComparer]::Ordinal.Compare($names[$index - 1], $names[$index]) -gt 0) { throw "ZIP entries are not ordinally sorted: $name" }
            }
            foreach ($entry in $archive.Entries) {
                if ($entry.FullName.StartsWith('/') -or $entry.FullName -match '(^|/)\.\.(/|$)' -or $entry.FullName -match '(?i)(^|/)(SAVE|REPLAY|RESCUE|LOG|Screenshots|bin|obj|\.git|\.vs)(/|$)' -or $entry.FullName -match '(?i)\.(exe|dll|pdb|dmp)$') {
                    if (-not ($name -like '*windows-x64.zip' -and $entry.FullName -eq 'PMDO-EOTA.exe')) { throw "Unsafe release entry: $($entry.FullName)" }
                }
            }
        } finally { $archive.Dispose() }
    }
    [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $one $zipNames[0]), $extract)
    $source = Join-Path $repoRoot 'quest\Echoes_of_the_Abyss'; $unpacked = Join-Path $extract 'Echoes_of_the_Abyss'
    $sourceFiles = @(Get-ChildItem -LiteralPath $source -Recurse -File)
    $unpackedFiles = @(Get-ChildItem -LiteralPath $unpacked -Recurse -File)
    if ($sourceFiles.Count -ne $unpackedFiles.Count) { throw 'Extracted Quest file count differs from source.' }
    foreach ($file in $sourceFiles) {
        $relative = $file.FullName.Substring($source.Length).TrimStart('\', '/')
        $other = Join-Path $unpacked $relative
        if (-not (Test-Path -LiteralPath $other) -or (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -cne (Get-FileHash -LiteralPath $other -Algorithm SHA256).Hash) { throw "Extracted Quest differs: $relative" }
    }
    & (Join-Path $PSScriptRoot 'Test-QuestPackage.ps1') -QuestRoot $unpacked | Out-Null

    $overlayExtract = Join-Path $temp 'overlay'; [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $one $zipNames[1]), $overlayExtract)
    foreach ($required in @(
        'PMDO-EOTA.exe', 'Play Echoes of the Abyss.cmd', 'EOTA-VerifyAndLaunch.ps1', 'EOTA-README.txt', 'release-manifest.json',
        'Sidebar\README.md', 'Sidebar\Strings\sidebar.resx', 'Sidebar\Strings\sidebar.de.resx',
        'EOTA-Licenses\Quest\PMDO-Origins-LICENSE.txt', 'EOTA-Licenses\Runtime\PMDODump.LICENSE', 'EOTA-Licenses\Runtime\PMDC.LICENSE',
        'EOTA-Licenses\Runtime\RogueEssence.LICENSE', 'EOTA-Licenses\Runtime\RogueElements.LICENSE',
        'EOTA-Licenses\Runtime\FNA.LICENSE', 'EOTA-Licenses\Runtime\NLua.LICENSE',
        'EOTA-Licenses\Runtime\DOTNET-LICENSE.txt', 'EOTA-Licenses\Runtime\DOTNET-ThirdPartyNotices.txt',
        'EOTA-Licenses\Runtime\RUNTIME-PACK-MICROSOFT-NETCORE-APP-RUNTIME-WIN-X64-LICENSE.txt',
        'EOTA-Licenses\Runtime\RUNTIME-PACK-MICROSOFT-NETCORE-APP-RUNTIME-WIN-X64-ThirdPartyNotices.txt',
        'EOTA-Licenses\Runtime\Source\NLua\KeraLua\LICENSE',
        'EOTA-Licenses\Runtime\Source\FNA\lib\FAudio\LICENSE',
        'EOTA-Licenses\Runtime\Source\FNA\lib\FNA3D\LICENSE',
        'EOTA-Licenses\Runtime\Source\FNA\lib\FNA3D\MojoShader\LICENSE.txt',
        'EOTA-Licenses\Runtime\Source\FNA\lib\SDL2-CS\LICENSE',
        'EOTA-Licenses\Runtime\Source\FNA\lib\Theorafile\licenses\LICENSE',
        'EOTA-Licenses\Runtime\NuGet\Newtonsoft.Json__13.0.2\NOTICE.txt',
        'EOTA-Licenses\Runtime\NuGet\Avalonia__0.10.0\NOTICE.txt',
        'EOTA-Licenses\Runtime\NuGet\SkiaSharp__2.80.2\NOTICE.txt',
        'EOTA-Licenses\Runtime\NuGet\ReactiveUI__12.1.1\NOTICE.txt',
        'EOTA-Licenses\Runtime\NuGet\DynamicData__6.17.14\NOTICE.txt',
        'EOTA-Licenses\Runtime\NuGet\Avalonia.Angle.Windows.Natives__2.1.0.2020091801\VENDORED-LICENSE.txt',
        'EOTA-Licenses\Runtime\NuGet\JetBrains.Annotations__10.3.0\VENDORED-LICENSE.txt',
        'EOTA-Licenses\Runtime\NuGet\JsonDiffPatch.Net__2.3.0\VENDORED-LICENSE.txt',
        'EOTA-Licenses\Runtime\EOTA-runtime-attestation.json')) {
        if (-not (Test-Path -LiteralPath (Join-Path $overlayExtract $required))) { throw "Overlay is missing: $required" }
    }
    $manifest = Get-Content -LiteralPath (Join-Path $overlayExtract 'release-manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($manifest.format -ne 2 -or $manifest.sourceCommit -cne $SourceCommit -or $manifest.publicTag -cne "v$version") { throw 'Overlay source/tag identity is wrong.' }
    if ($manifest.questTree -cne (& git -C $repoRoot rev-parse "$SourceCommit`:quest/Echoes_of_the_Abyss").Trim()) { throw 'Overlay Quest tree identity is wrong.' }
    if ($manifest.runtimeSha256 -cne (Get-FileHash -LiteralPath $RuntimeExecutable -Algorithm SHA256).Hash) { throw 'Overlay runtime hash does not match manifest.' }
    if ($manifest.runtimeContract -ne 3 -or
        $manifest.runtimePatchHead -cne [string]$patchManifest.ExpectedHead) {
        throw 'Overlay runtime contract or patch identity is wrong.'
    }
    $attestation = Get-Content -LiteralPath (Join-Path $overlayExtract 'EOTA-Licenses\Runtime\EOTA-runtime-attestation.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($attestation.dependencyArchiveLockSha256 -cne '7BD25D4272EBE7E63AA3A9230C833C7C8C4E5505DD441F4B29BB3F66F717416E') { throw 'NuGet archive graph lock is wrong.' }
    foreach ($package in @($attestation.packages)) {
        if ([string]::IsNullOrWhiteSpace([string]$package.nupkgSha512) -or [string]::IsNullOrWhiteSpace([string]$package.nupkgSha256) -or [string]::IsNullOrWhiteSpace([string]$package.nugetContentHash)) { throw "NuGet package hashes are missing: $($package.idVersion)" }
        $noticeName = ([string]$package.idVersion) -replace '[^A-Za-z0-9._-]+', '__'
        if (-not (Test-Path -LiteralPath (Join-Path $overlayExtract "EOTA-Licenses\Runtime\NuGet\$noticeName\NOTICE.txt"))) { throw "Overlay is missing NuGet notice coverage: $($package.idVersion)" }
    }
    foreach ($identity in @('Avalonia.Angle.Windows.Natives/2.1.0.2020091801', 'JetBrains.Annotations/10.3.0', 'JsonDiffPatch.Net/2.3.0')) {
        $package = @($attestation.packages | Where-Object { $_.idVersion -ceq $identity })
        if ($package.Count -ne 1 -or $null -eq $package[0].vendoredLicense -or [string]::IsNullOrWhiteSpace([string]$package[0].vendoredLicense.sha256)) {
            throw "Missing/URL-only NuGet license is not pinned and bundled: $identity"
        }
        $noticeName = $identity -replace '[^A-Za-z0-9._-]+', '__'
        $licensePath = Join-Path $overlayExtract "EOTA-Licenses\Runtime\NuGet\$noticeName\VENDORED-LICENSE.txt"
        if ((Get-FileHash -LiteralPath $licensePath -Algorithm SHA256).Hash -cne [string]$package[0].vendoredLicense.sha256) {
            throw "Vendored NuGet license hash is wrong: $identity"
        }
    }
    foreach ($entry in @($manifest.files)) {
        $file = Join-Path $overlayExtract ([string]$entry.path).Replace('/', '\')
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Manifest entry is missing: $($entry.path)" }
        $item = Get-Item -LiteralPath $file
        if ($item.Length -ne [long]$entry.size -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -cne [string]$entry.sha256) { throw "Manifest entry differs: $($entry.path)" }
    }
    $launcherText = Get-Content -LiteralPath (Join-Path $overlayExtract 'EOTA-VerifyAndLaunch.ps1') -Raw
    foreach ($marker in @('BE28B5D0636B49A2BCC55BF3BA461AD3BEC76D35FB9CDD1318F68E98697AA794', "'-appdata'", "'-quest'", 'Remove-Item', 'MODS/Echoes_of_the_Abyss')) {
        if ($launcherText -notmatch [regex]::Escape($marker)) { throw "Hardened launcher marker is missing: $marker" }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $one 'SHA256SUMS.txt'))) { throw 'SHA256SUMS.txt is missing.' }

    $tamperedRoot = Join-Path $temp 'tampered-runtime'; New-Item -ItemType Directory -Path $tamperedRoot | Out-Null
    $tampered = Join-Path $tamperedRoot 'PMDO-EOTA.exe'; Copy-Item -LiteralPath $RuntimeExecutable -Destination $tampered
    foreach ($notice in @(Get-ChildItem -LiteralPath (Split-Path -Parent $RuntimeExecutable) -File | Where-Object { $_.Name -like 'DOTNET-*' -or $_.Name -like 'RUNTIME-PACK-*' })) {
        Copy-Item -LiteralPath $notice.FullName -Destination $tamperedRoot
    }
    Copy-Item -LiteralPath (Join-Path (Split-Path -Parent $RuntimeExecutable) 'NUGET-NOTICES') -Destination $tamperedRoot -Recurse
    [IO.File]::AppendAllText($tampered, 'tampered')
    $rejected = $false
    try { & $newPackages -RuntimeExecutable $tampered -RuntimeAttestation $RuntimeAttestation -UpstreamRoot $UpstreamRoot -SourceCommit $SourceCommit -OutputDirectory (Join-Path $temp 'rejected') | Out-Null } catch { $rejected = $_.Exception.Message -match 'attestation' }
    if (-not $rejected) { throw 'Packager accepted a runtime that differs from its attestation.' }

    [pscustomobject]@{ Result = 'Pass'; Packages = $zipNames; RuntimeSha256 = $manifest.runtimeSha256; ManifestFiles = @($manifest.files).Count }
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
