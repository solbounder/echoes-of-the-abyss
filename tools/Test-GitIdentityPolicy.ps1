[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$policy = Join-Path $PSScriptRoot 'Invoke-GitIdentityPolicy.ps1'
$temp = Join-Path ([IO.Path]::GetTempPath()) ("identity-policy-" + [guid]::NewGuid())
try {
    New-Item -ItemType Directory -Path $temp | Out-Null
    & git -C $temp init -q
    & git -C $temp config user.name solbounder
    & git -C $temp config user.email '305808360+solbounder@users.noreply.github.com'
    & $policy -Mode PreCommit -Repository $temp
    $goodMessage = Join-Path $temp 'good-message'; [IO.File]::WriteAllText($goodMessage, 'safe change')
    & $policy -Mode CommitMessage -Repository $temp -CommitMessagePath $goodMessage
    $badMessage = Join-Path $temp 'bad-message'; [IO.File]::WriteAllText($badMessage, ('private-identifi' + 'der'))
    $failed = $false; try { & $policy -Mode CommitMessage -Repository $temp -CommitMessagePath $badMessage } catch { $failed = $true }
    if (-not $failed) { throw 'Forbidden commit-message fixture was accepted.' }
    $badName = ('private-identifi' + 'der'); & git -C $temp config user.name $badName
    $failed = $false; try { & $policy -Mode PreCommit -Repository $temp } catch { $failed = $true }
    if (-not $failed) { throw 'Wrong author fixture was accepted.' }

    & git -C $temp config user.name solbounder
    [IO.File]::WriteAllText((Join-Path $temp 'policy-fixture.txt'), 'safe content')
    & git -C $temp add policy-fixture.txt
    & git -C $temp commit -q -m 'test: safe identity'
    $goodCommit = (& git -C $temp rev-parse HEAD).Trim()
    $unicodePath = Join-Path $temp 'Pokémon Square.ogg'
    [IO.File]::WriteAllText($unicodePath, 'safe Unicode path content')
    & git -C $temp add -- 'Pokémon Square.ogg'
    & git -C $temp commit -q -m 'test: safe Unicode path'
    & git -C $temp rm -q -- policy-fixture.txt
    & git -C $temp commit -q -m 'test: safe deleted path'
    $goodCommit = (& git -C $temp rev-parse HEAD).Trim()
    $zeroCommit = '0' * 40
    $prePushInput = Join-Path $temp 'pre-push-input'
    [IO.File]::WriteAllText($prePushInput,
        "refs/heads/main $goodCommit refs/heads/main $zeroCommit")
    & $policy -Mode PrePush -Repository $temp -PrePushInputPath $prePushInput

    & git -C $temp config user.name $badName
    & git -C $temp commit -q --allow-empty -m 'test: rejected identity'
    $badCommit = (& git -C $temp rev-parse HEAD).Trim()
    $failed = $false
    try {
        [IO.File]::WriteAllText($prePushInput,
            "refs/heads/main $badCommit refs/heads/main $goodCommit")
        & $policy -Mode PrePush -Repository $temp -PrePushInputPath $prePushInput
    } catch {
        $failed = $true
    }
    if (-not $failed) { throw 'Wrong outgoing commit identity was accepted.' }

    & git -C $temp config user.name solbounder
    & git -C $temp tag -a policy-good $goodCommit -m 'safe tag'
    $goodTag = (& git -C $temp rev-parse refs/tags/policy-good).Trim()
    [IO.File]::WriteAllText($prePushInput,
        "refs/tags/policy-good $goodTag refs/tags/policy-good $zeroCommit")
    & $policy -Mode PrePush -Repository $temp -PrePushInputPath $prePushInput

    & git -C $temp config user.name $badName
    & git -C $temp tag -a policy-bad $goodCommit -m 'safe tag'
    $badTag = (& git -C $temp rev-parse refs/tags/policy-bad).Trim()
    [IO.File]::WriteAllText($prePushInput,
        "refs/tags/policy-bad $badTag refs/tags/policy-bad $zeroCommit")
    $failed = $false
    try {
        & $policy -Mode PrePush -Repository $temp -PrePushInputPath $prePushInput
    } catch {
        $failed = $true
    }
    if (-not $failed) { throw 'Wrong annotated tag identity was accepted.' }

    & git -C $temp config user.name solbounder
    & git -C $temp tag -a policy-bad-message $goodCommit -m $badName
    $badMessageTag = (& git -C $temp rev-parse refs/tags/policy-bad-message).Trim()
    [IO.File]::WriteAllText($prePushInput,
        "refs/tags/policy-bad-message $badMessageTag refs/tags/policy-bad-message $zeroCommit")
    $failed = $false
    try {
        & $policy -Mode PrePush -Repository $temp -PrePushInputPath $prePushInput
    } catch {
        $failed = $true
    }
    if (-not $failed) { throw 'Forbidden annotated tag message was accepted.' }

    & git -C $temp tag -a policy-nested refs/tags/policy-bad -m 'safe outer tag'
    $nestedTag = (& git -C $temp rev-parse refs/tags/policy-nested).Trim()
    [IO.File]::WriteAllText($prePushInput,
        "refs/tags/policy-nested $nestedTag refs/tags/policy-nested $zeroCommit")
    $failed = $false
    try {
        & $policy -Mode PrePush -Repository $temp -PrePushInputPath $prePushInput
    } catch {
        $failed = $true
    }
    if (-not $failed) { throw 'Wrong nested tag identity was accepted.' }

    [pscustomobject]@{
        Passed = $true
        PositiveAndNegativeCases = $true
        PrePushCases = $true
        UnicodeAndDeletedPathCases = $true
        AnnotatedTagCases = $true
        AnnotatedTagMessageCases = $true
        NestedTagCases = $true
    }
} finally { if (Test-Path $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
