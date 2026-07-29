[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [string]$QuestRoot
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($QuestRoot)) {
    $QuestRoot = Join-Path (Split-Path -Parent $PSScriptRoot) `
        'quest\Echoes_of_the_Abyss'
}
Add-Type -AssemblyName System.IO.Compression
$packagePath = (Resolve-Path -LiteralPath $Package).Path
$quest = (Resolve-Path -LiteralPath $QuestRoot).Path
[xml]$mod = [IO.File]::ReadAllText((Join-Path $quest 'Mod.xml'), [Text.Encoding]::UTF8)
if ([string]$mod.Header.Version -cne '0.8.6') {
    throw 'Android Quest update must audit Quest 0.8.6.'
}
$source = @{}
foreach ($file in @(Get-ChildItem -LiteralPath $quest -Recurse -File)) {
    $relative = $file.FullName.Substring($quest.Length + 1).Replace('\', '/')
    $source['Echoes_of_the_Abyss/' + $relative] = $file
}
$stream = [IO.File]::OpenRead($packagePath)
try {
    $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Read, $false)
    try {
        $names = @($archive.Entries.FullName)
        if ($names.Count -ne $source.Count -or @($names | Group-Object -CaseSensitive | Where-Object Count -gt 1).Count -gt 0 -or
            $names -cnotcontains 'Echoes_of_the_Abyss/Mod.xml') {
            throw 'Android Quest update has an unexpected, duplicate, or unwrapped file set.'
        }
        foreach ($entry in $archive.Entries) {
            if (!$source.ContainsKey($entry.FullName) -or $entry.FullName.StartsWith('/') -or
                $entry.FullName -match '(^|/)\.\.(/|$)' -or
                $entry.FullName -match '(?i)\.(apk|exe|dll|rssv|rsqs|rgrs)$' -or
                $entry.FullName -match '(^|/)(SAVE|REPLAY|RESCUE)(/|$)' -or
                $entry.LastWriteTime.DateTime -ne [datetime]::new(1980, 1, 1, 0, 0, 0)) {
                throw "Unsafe Android Quest entry: $($entry.FullName)"
            }
            $entryStream = $entry.Open()
            try {
                $sha = [Security.Cryptography.SHA256]::Create()
                try { $actualHash = [BitConverter]::ToString($sha.ComputeHash($entryStream)).Replace('-', '') }
                finally { $sha.Dispose() }
            } finally { $entryStream.Dispose() }
            $file = $source[$entry.FullName]
            if ($entry.Length -ne $file.Length -or $actualHash -cne (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash) {
                throw "Android Quest entry differs from source: $($entry.FullName)"
            }
        }
    } finally { $archive.Dispose() }
} finally { $stream.Dispose() }

[pscustomobject]@{
    Passed = $true
    Package = $packagePath
    Entries = $source.Count
    SHA256 = (Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash
    AtomicFullQuestReplacement = $true
}
