[CmdletBinding()]
param(
    [switch]$SkipHistory,
    [switch]$SkipLocalConfiguration
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$forbiddenTokens = @(
    ('Voun' + 'der'),
    ('Finn' + ' Jauns'),
    ('f.jauns' + '@' + 'gmail' + '.com'),
    ('timaehrendorf' + '@' + 'gmail' + '.com')
)
$forbidden = '(?i)' + (($forbiddenTokens |
    ForEach-Object { [regex]::Escape($_) }) -join '|')
$releaseName = 'solbounder'
$releaseEmail = '305808360+solbounder@users.noreply.github.com'
$findings = [System.Collections.Generic.List[string]]::new()

if (-not $SkipLocalConfiguration) {
    if ((& git -C $root config --local --get user.name) -cne $releaseName -or
        (& git -C $root config --local --get user.email) -cne $releaseEmail -or
        (& git -C $root config --local --get user.useConfigOnly) -cne 'true' -or
        (& git -C $root config --local --get core.hooksPath) -cne '.githooks') {
        $findings.Add('Local Git identity or hooks configuration does not match the policy.')
    }
}

function Test-IdentityText([string]$Scope, [string]$Text) {
    if ($Text -match $forbidden) { $findings.Add("$Scope contains a forbidden identity.") }
}

$publicPaths = @(& git -c core.quotepath=false -C $root ls-files `
    --cached --others --exclude-standard)
if ($LASTEXITCODE -ne 0) { throw 'Unable to enumerate public repository files.' }
foreach ($relative in $publicPaths) {
    $path = Join-Path $root $relative
    # A working-tree verification may intentionally replace tracked files
    # before the port itself is committed. Deleted index entries have no
    # public bytes to inspect.
    if (-not (Test-Path -LiteralPath $path)) { continue }
    $file = Get-Item -LiteralPath $path -Force -ErrorAction Stop
    if ($file.Length -gt 5MB) { continue }
    try {
        $bytes = [IO.File]::ReadAllBytes($path)
        if ($bytes -contains 0) { continue }
        Test-IdentityText $relative ([Text.Encoding]::UTF8.GetString($bytes))
    } catch { $findings.Add("Unable to scan $relative`: $($_.Exception.Message)") }
}

if (-not $SkipHistory) {
    $history = & git -C $root log --all --format='%H%x09%an%x09%ae%x09%cn%x09%ce'
    if ($LASTEXITCODE -ne 0) { throw 'Unable to inspect Git history.' }
    foreach ($line in $history) {
        $parts = @($line -split "`t")
        if ($parts.Count -ne 5 -or
            $parts[1] -cne $releaseName -or $parts[2] -cne $releaseEmail -or
            $parts[3] -cne $releaseName -or $parts[4] -cne $releaseEmail) {
            $findings.Add("Git commit $($parts[0]) has a non-release author or committer.")
        }
    }
    Test-IdentityText 'Git commit messages' ((& git -C $root log --all `
        --format='%B') -join [Environment]::NewLine)
    foreach ($token in $forbiddenTokens) {
        $historicalMatches = @(& git -C $root log --all --format='%H' `
            -S $token -- .)
        if ($LASTEXITCODE -ne 0) {
            throw "Unable to scan historical blobs for a forbidden identity."
        }
        if ($historicalMatches.Count -gt 0) {
            $findings.Add('Reachable Git history contains a forbidden identity in file content.')
        }
    }
    foreach ($ref in @(& git -C $root for-each-ref --format='%(refname)')) {
        Test-IdentityText "Git ref $ref" $ref
    }
    Test-IdentityText 'Annotated Git tag messages' ((& git -C $root `
        for-each-ref refs/tags --format='%(contents)') -join `
        [Environment]::NewLine)
    $tags = & git -C $root for-each-ref refs/tags --format='%(refname)%09%(objecttype)%09%(taggername)%09%(taggeremail:trim)'
    if ($LASTEXITCODE -ne 0) { throw 'Unable to inspect Git tag identities.' }
    foreach ($line in $tags) {
        $parts = @($line -split "`t", 4)
        if ($parts.Count -eq 4 -and $parts[1] -ceq 'tag' -and
            ($parts[2] -cne $releaseName -or $parts[3] -cne $releaseEmail)) {
            $findings.Add("Annotated Git tag $($parts[0]) has a non-release tagger.")
        }
    }
}

if ($findings.Count -gt 0) { throw "Public identity check failed:`n$($findings -join [Environment]::NewLine)" }
[pscustomobject]@{ Passed = $true; HistoryChecked = -not $SkipHistory; AllowedIdentity = "$releaseName / $releaseEmail" }
