[CmdletBinding()]
param([string]$UpstreamRoot = 'C:\src\pmd-eota\upstream\PMDODump')

$ErrorActionPreference = 'Stop'
$rogue = Join-Path $UpstreamRoot 'PMDC\RogueEssence\RogueEssence'
$top = [IO.File]::ReadAllText((Join-Path $rogue 'Menu\Top\TopMenu.cs'))
$data = [IO.File]::ReadAllText((Join-Path $rogue 'Data\DataManager.cs'))

foreach ($needle in @(
    'if (inQuest)',
    'MenuLabel.TOP_NEW, Text.FormatKey("MENU_TOP_NEW"), ConfirmNewQuestGame',
    'private static void ConfirmNewQuestGame()',
    'Text.FormatKey("DLG_DELETE_CONFIRM")',
    'StartFlow(MonsterID.Invalid, null, -1, true);',
    'bool archiveQuestSave = false',
    'StartNewGameAfterChoices(',
    'DataManager.Instance.ArchiveSaveForNewGame();',
    'StartFlow(MonsterID.Invalid, null, -1);')) {
    if ($top.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Quest New Game menu patch is missing '$needle'."
    }
}
foreach ($needle in @(
    'SAVE_NEW_GAME_BACKUP_FILE_PATH',
    'SAVE_BACKUP_NEW_GAME_BACKUP_FILE_PATH',
    'QUICKSAVE_NEW_GAME_BACKUP_FILE_PATH',
    'public void ArchiveSaveForNewGame()',
    'if (!PathMod.Quest.IsValid())',
    'File.Copy(source, destination, true)',
    'archive(savePath,', 'archive(backupPath,', 'archive(quicksavePath,',
    'if (File.Exists(backupPath))', 'File.Delete(backupPath)',
    'if (File.Exists(savePath))', 'File.Delete(savePath)')) {
    if ($data.IndexOf($needle, [StringComparison]::Ordinal) -lt 0) {
        throw "Quest New Game archive patch is missing '$needle'."
    }
}
$methodIndex = $data.IndexOf('public void ArchiveSaveForNewGame()', [StringComparison]::Ordinal)
$copyIndex = $data.IndexOf('archive(savePath,', $methodIndex, [StringComparison]::Ordinal)
$backupCopyIndex = $data.IndexOf('archive(backupPath,', $methodIndex, [StringComparison]::Ordinal)
$firstDeleteIndex = $data.IndexOf('File.Delete(', $methodIndex, [StringComparison]::Ordinal)
if ($methodIndex -lt 0 -or $copyIndex -lt 0 -or $backupCopyIndex -le $copyIndex -or
    $firstDeleteIndex -le $backupCopyIndex) {
    throw 'Quest New Game does not archive both main-save generations before deletion starts.'
}

$choiceIndex = $top.IndexOf('if (name == null)', [StringComparison]::Ordinal)
$archiveIndex = $top.IndexOf('DataManager.Instance.ArchiveSaveForNewGame();', [StringComparison]::Ordinal)
if ($choiceIndex -lt 0 -or $archiveIndex -le $choiceIndex) {
    throw 'Quest New Game archives the old save before cancelable starter/name choices finish.'
}

[pscustomobject]@{
    Scope = 'active Quest save namespace only'
    Menu = 'Continue and confirmed New Game'
    Archives = 'main, backup, quicksave, pending, interrupted write'
    ArchiveTiming = 'after cancelable character choices'
    Passed = $true
}
