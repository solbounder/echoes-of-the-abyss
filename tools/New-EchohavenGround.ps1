[CmdletBinding()]
param(
    [string]$RuntimeRoot = 'C:\src\pmd-eota\runtime\win-x64',
    [string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump',
    [string]$OutputPath,
    [switch]$ResetCanonical,
    [string]$BackupRoot = 'C:\src\pmd-eota\backups\echohaven-generator',
    [int]$TimeoutSeconds = 90
)

$ErrorActionPreference = 'Stop'
$runtime = [IO.Path]::GetFullPath($RuntimeRoot)
$upstream = [IO.Path]::GetFullPath($UpstreamRoot)
$repoRoot = Split-Path -Parent $PSScriptRoot
$canonical = [IO.Path]::GetFullPath((Join-Path $repoRoot `
    'quest\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'))
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $OutputPath = if ($ResetCanonical) {
        $canonical
    } else {
        Join-Path $repoRoot 'artifacts\echohaven-scaffold\eota_echohaven.rsground'
    }
}
$output = [IO.Path]::GetFullPath($OutputPath)
$executable = Join-Path $runtime 'PMDC.exe'
$logPath = Join-Path $runtime ('LOG\{0:yyyy-MM-dd}.txt' -f [DateTime]::Now)
$sourcePath = Join-Path $upstream 'DumpAsset\Data\Ground\base_camp_2.rsground'
$sourceHash = '100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140'

if ($output -ieq $canonical -and -not $ResetCanonical) {
    throw @"
The versioned Echohaven map is manually authored production data. Refusing to
replace it with the scaffold generator. Pass -ResetCanonical explicitly when
an intentional reset is required; ordinary generation writes to artifacts.
"@
}
$runtimeGround = Join-Path $runtime `
    'MODS\Echoes_of_the_Abyss\Data\Ground\eota_echohaven.rsground'

if (Get-Process PMDC -ErrorAction SilentlyContinue) {
    throw 'Close PMDC before generating the Echohaven ground map.'
}
if (-not (Test-Path -LiteralPath $executable)) {
    throw "PMDC runtime not found at '$runtime'."
}
if (-not (Test-Path -LiteralPath $sourcePath)) {
    throw "Pinned Origins Base Town source not found at '$sourcePath'."
}
$actualSourceHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $sourcePath).Hash
if ($actualSourceHash -cne $sourceHash) {
    throw "Pinned Origins Base Town hash mismatch. Expected '$sourceHash', got '$actualSourceHash'."
}
& (Join-Path $PSScriptRoot 'Install-Quest.ps1') -RuntimeRoot $runtime | Out-Null

if ($ResetCanonical) {
    $backupDirectory = Join-Path ([IO.Path]::GetFullPath($BackupRoot)) `
        (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
    New-Item -ItemType Directory -Force -Path $backupDirectory | Out-Null
    Copy-Item -LiteralPath $canonical -Destination `
        (Join-Path $backupDirectory 'source-before-reset.rsground')
    Copy-Item -LiteralPath $runtimeGround -Destination `
        (Join-Path $backupDirectory 'runtime-before-reset.rsground')
}
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $output) | Out-Null

$token = [Guid]::NewGuid().ToString('N')
$resultPath = Join-Path $runtime "LOG\eota-ground-generation-$token.result"
Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
$info = New-Object Diagnostics.ProcessStartInfo
$info.FileName = $executable
$info.Arguments = '-dev -lang en -quest Echoes_of_the_Abyss'
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $true
$info.WindowStyle = [Diagnostics.ProcessWindowStyle]::Hidden
$info.EnvironmentVariables['EOTA_SMOKE_TOKEN'] = $token
$info.EnvironmentVariables['EOTA_GENERATE_ECHOHAVEN_GROUND'] = $output
$info.EnvironmentVariables['EOTA_GENERATE_ECHOHAVEN_GROUND_RESULT'] = $resultPath
$info.EnvironmentVariables['EOTA_ECHOHAVEN_BASE_GROUND_SOURCE'] = $sourcePath
$process = [Diagnostics.Process]::Start($info)

function Stop-OwnedClient($OwnedProcess) {
    if ($OwnedProcess) {
        $OwnedProcess.Refresh()
        if (-not $OwnedProcess.HasExited) {
            Stop-Process -Id $OwnedProcess.Id -Force
            $OwnedProcess.WaitForExit()
        }
    }
    foreach ($client in @(Get-Process PMDC -ErrorAction SilentlyContinue | Where-Object {
        $_.Path -and $_.Path -ieq $executable
    })) {
        Stop-Process -Id $client.Id -Force
        $client.WaitForExit()
    }
}

try {
    $expected = '[EOTA] echohaven_ground_generated path=' + $output +
        ' size=138x96 tex_size=1 source_sha256=' + $sourceHash +
        ' entry=entrance'
    $expectedEntities = '[EOTA] echohaven_ground_entities objects=' +
        'Abyss_Gate,Team_House_Entrance,Post_Office,Kecleon_Stall,Recruitment_Focus,Timburr_Site,' +
        'Bank_Service,Storage_Service,Training_Service,Audino_Service,Cafe_Service,' +
        'Bidoof_Service,Noctowl_Service,Klefki_Service,Kirlia_Service,' +
        'Croagunk_Service,Combee_Service,Porygon2_Service,Makuhita_Service,' +
        'West_Expedition_Exit,North_Expedition_Exit,East_Expedition_Exit,' +
        'EOTA_Hub_Layout_V10,' +
        'Stump_Table_West,Stump_Table_East,Bidoof_Table,Bidoof_Supplies,' +
        'Noctowl_Board,Klefki_Chest ' +
        'chars=Xatu,Kecleon,Timburr,Duskull,Kangaskhan,Electivire,Dusknoir,Celebi,Chatot,Audino,' +
        'Spinda,Bidoof,Noctowl,Klefki,Kirlia,Croagunk,Combee,Porygon2,Makuhita,' +
        'Visitor_Sentret,Visitor_Rattata,Visitor_Zigzagoon,' +
        'Builder_Machop,Builder_Geodude,Builder_Diglett,' +
        'Garden_Budew,Garden_Bellossom,Garden_Sunflora,' +
        'Resident_Marill,Resident_Skitty,Resident_Togetic'
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    $ready = $false
    while ([DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path -LiteralPath $resultPath) {
            try { $result = [IO.File]::ReadAllText($resultPath) } catch [IO.IOException] { $result = '' }
            if ($result -ceq "token=$token output=$output") {
                $ready = $true
                break
            }
        }
        if (Test-Path -LiteralPath $logPath) {
            try { $text = [IO.File]::ReadAllText($logPath) } catch [IO.IOException] { continue }
            $start = $text.LastIndexOf(
                "[EOTA] echohaven_ground_generation_token=$token",
                [StringComparison]::Ordinal)
            if ($start -ge 0) {
                $session = $text.Substring($start)
                if ($session.IndexOf('Exception Depth:', [StringComparison]::Ordinal) -ge 0 -or
                    $session.IndexOf('LuaScriptException', [StringComparison]::Ordinal) -ge 0) {
                    throw 'Echohaven ground generation encountered a runtime exception.'
                }
                if ($session.IndexOf($expected, [StringComparison]::Ordinal) -ge 0 -and
                    $session.IndexOf($expectedEntities, [StringComparison]::Ordinal) -ge 0) {
                    $ready = $true
                    break
                }
            }
        }
        $process.Refresh()
        if ($process.HasExited) { break }
    }
    if (-not $ready) {
        throw "Echohaven ground generation did not complete within $TimeoutSeconds seconds."
    }
} finally {
    Stop-OwnedClient $process
    Remove-Item -LiteralPath $resultPath -Force -ErrorAction SilentlyContinue
}

if (-not (Test-Path -LiteralPath $output)) {
    throw "Ground generator reported success but '$output' is missing."
}
if ($ResetCanonical) {
    Copy-Item -LiteralPath $canonical -Destination $runtimeGround -Force
}

[pscustomobject]@{
    Asset = 'eota_echohaven'
    Width = 138
    Height = 96
    TexSize = 1
    Entry = 'entrance'
    Source = $sourcePath
    SourceSHA256 = $sourceHash
    Objects = 'Abyss_Gate,Team_House_Entrance,Post_Office,Kecleon_Stall,Recruitment_Focus,Timburr_Site,Bank_Service,Storage_Service,Training_Service,Audino_Service,Cafe_Service,Bidoof_Service,Noctowl_Service,Klefki_Service,Kirlia_Service,Croagunk_Service,Combee_Service,Porygon2_Service,Makuhita_Service,West_Expedition_Exit,North_Expedition_Exit,East_Expedition_Exit,EOTA_Hub_Layout_V10,Stump_Table_West,Stump_Table_East,Bidoof_Table,Bidoof_Supplies,Noctowl_Board,Klefki_Chest'
    Characters = 'Xatu,Kecleon,Timburr,Duskull,Kangaskhan,Electivire,Dusknoir,Celebi,Chatot,Audino,Spinda,Bidoof,Noctowl,Klefki,Kirlia,Croagunk,Combee,Porygon2,Makuhita,Visitor_Sentret,Visitor_Rattata,Visitor_Zigzagoon,Builder_Machop,Builder_Geodude,Builder_Diglett,Garden_Budew,Garden_Bellossom,Garden_Sunflora,Resident_Marill,Resident_Skitty,Resident_Togetic'
    Output = $output
    CanonicalReset = [bool]$ResetCanonical
    BackupDirectory = if ($ResetCanonical) { $backupDirectory } else { $null }
    Bytes = (Get-Item -LiteralPath $output).Length
}
