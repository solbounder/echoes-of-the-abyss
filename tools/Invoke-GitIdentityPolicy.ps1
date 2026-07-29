[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('PreCommit', 'CommitMessage', 'PrePush')][string]$Mode,
    [string]$Repository,
    [string]$CommitMessagePath,
    [string]$PrePushInputPath
)

$ErrorActionPreference = 'Stop'
if (-not $Repository) {
    $Repository = Split-Path -Parent $PSScriptRoot
}
$expectedName = 'solbounder'
$expectedEmail = '305808360+solbounder@users.noreply.github.com'
$forbiddenTokens = @(('private-identifi' + 'der'), ('private' + ' identity'), ('private-identity' + '@' + 'gmail.com'), ('private-identity-2' + '@' + 'gmail.com'))
$forbiddenPattern = '(?i)' + (($forbiddenTokens | ForEach-Object { [regex]::Escape($_) }) -join '|')

function Invoke-Git([string[]]$Arguments) {
    $result = & git -c core.quotepath=false -C $Repository @Arguments
    if ($LASTEXITCODE -ne 0) { throw "git $($Arguments -join ' ') failed." }
    return @($result)
}
function Assert-Identity([string]$Name, [string]$Email, [string]$Scope) {
    if ($Name -cne $expectedName -or $Email -cne $expectedEmail) { throw "$Scope must be $expectedName <$expectedEmail>." }
}
function Assert-NoForbiddenText([string]$Text, [string]$Scope) {
    if ($Text -match $forbiddenPattern) { throw "$Scope contains a forbidden public identity." }
}
function Assert-Commit([string]$Commit) {
    $parts = (Invoke-Git @('show', '-s', '--format=%an%x09%ae%x09%cn%x09%ce%x09%B', $Commit)) -join "`n"
    $fields = $parts -split "`t", 5
    if ($fields.Count -ne 5) { throw "Unable to read identity for $Commit." }
    Assert-Identity $fields[0] $fields[1] "Author of $Commit"
    Assert-Identity $fields[2] $fields[3] "Committer of $Commit"
    Assert-NoForbiddenText $fields[4] "Commit message of $Commit"
}
function Assert-CommitFiles([string]$Commit) {
    foreach ($path in Invoke-Git @('diff-tree', '--no-commit-id', '--name-only', '-r', '--root', $Commit)) {
        if ([string]::IsNullOrWhiteSpace($path)) { continue }
        $present = @(Invoke-Git @('ls-tree', '-r', '--name-only', $Commit, '--', $path))
        if ($present -cnotcontains $path) { continue }
        $content = Invoke-Git @('show', "$Commit`:$path")
        Assert-NoForbiddenText (($content -join "`n")) "$path in $Commit"
    }
}
function Assert-TagObjects([string]$Object) {
    $currentObject = $Object
    $objectType = (Invoke-Git @('cat-file', '-t', $currentObject)) -join ''
    while ($objectType -ceq 'tag') {
        $rawTag = (Invoke-Git @('cat-file', 'tag', $currentObject)) -join "`n"
        $tagger = [regex]::Match($rawTag,
            '(?m)^tagger (.*) <([^>]+)> \d+ [+-]\d+$')
        if (-not $tagger.Success) {
            throw "Unable to read tagger identity for $currentObject."
        }
        Assert-Identity $tagger.Groups[1].Value $tagger.Groups[2].Value `
            "Tagger of $currentObject"
        $message = [regex]::Match($rawTag, '(?s)\r?\n\r?\n(.*)$')
        if ($message.Success) {
            Assert-NoForbiddenText $message.Groups[1].Value `
                "Tag message of $currentObject"
        }
        $target = [regex]::Match($rawTag, '(?m)^object ([0-9a-f]+)$')
        if (-not $target.Success) {
            throw "Unable to read target object for $currentObject."
        }
        $currentObject = $target.Groups[1].Value
        $objectType = (Invoke-Git @('cat-file', '-t', $currentObject)) -join ''
    }
}

switch ($Mode) {
    'PreCommit' {
        $authorIdentity = (& git -C $Repository var GIT_AUTHOR_IDENT) -join "`n"
        $committerIdentity = (& git -C $Repository var GIT_COMMITTER_IDENT) -join "`n"
        $authorMatch = [regex]::Match($authorIdentity, '^(.*) <([^>]+)> \d+ [+-]\d+$')
        $committerMatch = [regex]::Match($committerIdentity, '^(.*) <([^>]+)> \d+ [+-]\d+$')
        if (-not $authorMatch.Success -or -not $committerMatch.Success) { throw 'Unable to read Git author or committer identity.' }
        Assert-Identity $authorMatch.Groups[1].Value $authorMatch.Groups[2].Value 'Commit author'
        Assert-Identity $committerMatch.Groups[1].Value $committerMatch.Groups[2].Value 'Commit committer'
    }
    'CommitMessage' {
        if (-not $CommitMessagePath) { throw 'CommitMessagePath is required.' }
        Assert-NoForbiddenText ([IO.File]::ReadAllText((Resolve-Path -LiteralPath $CommitMessagePath))) 'Commit message'
    }
    'PrePush' {
        if (-not $PrePushInputPath) { throw 'PrePushInputPath is required.' }
        $lines = @([IO.File]::ReadAllLines(
            (Resolve-Path -LiteralPath $PrePushInputPath)))
        foreach ($line in $lines) {
            $parts = $line -split ' '
            if ($parts.Count -ne 4) { throw "Invalid pre-push input: $line" }
            Assert-NoForbiddenText "$($parts[0]) $($parts[2])" 'Outgoing ref'
            if ($parts[1] -match '^0+$') { continue }
            if ($parts[2] -like 'refs/tags/*') {
                Assert-TagObjects $parts[1]
            }
            $range = if ($parts[3] -match '^0+$') { $parts[1] } else { "$($parts[3])..$($parts[1])" }
            foreach ($commit in Invoke-Git @('rev-list', $range)) { Assert-Commit $commit; Assert-CommitFiles $commit }
        }
    }
}
