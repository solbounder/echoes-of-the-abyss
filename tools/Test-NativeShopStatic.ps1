[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptRoot = Join-Path $repoRoot `
    'quest\Echoes_of_the_Abyss\Data\Script\echoes_of_the_abyss'
$shopPath = Join-Path $scriptRoot 'shop.lua'
$statePath = Join-Path $scriptRoot 'state.lua'
$runPath = Join-Path $scriptRoot 'run.lua'
$mainPath = Join-Path $scriptRoot 'main.lua'
$townHubPath = Join-Path $scriptRoot 'town_hub.lua'
$resourceRoot = Join-Path $scriptRoot 'ground\eota_echohaven'

foreach ($path in @($shopPath, $statePath, $runPath, $mainPath, $townHubPath)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Native shop dependency is missing: $path"
    }
}

$shop = [IO.File]::ReadAllText($shopPath)
$state = [IO.File]::ReadAllText($statePath)
$run = [IO.File]::ReadAllText($runPath)
$main = [IO.File]::ReadAllText($mainPath)
$townHub = [IO.File]::ReadAllText($townHubPath)

function Assert-Contains([string]$Text, [string]$Needle, [string]$Message) {
    if ($Text.IndexOf($Needle, [StringComparison]::Ordinal) -lt 0) {
        throw "$Message Missing: $Needle"
    }
}

function Assert-Ordered([string]$Text, [string[]]$Needles, [string]$Message) {
    $offset = 0
    foreach ($needle in $Needles) {
        $index = $Text.IndexOf($needle, $offset, [StringComparison]::Ordinal)
        if ($index -lt 0) {
            throw "$Message Missing or out of order: $needle"
        }
        $offset = $index + $needle.Length
    }
}

foreach ($needle in @(
    "Shop.POOL_ADDITIONS = {", '[0] = {', '[1] = {', '[2] = {',
    "Shop.STOCK_SIZE_BY_TIER = { [0] = 4, [1] = 6, [2] = 8 }",
    'for tier = 0, town_tier do', 'for index = 1, #additions do',
    'return 100 + 100 * selected.Shop.RefreshCount',
    '_DATA.Save.Rand:Next(#candidates) + 1',
    'table.sort(stock, function(left, right)',
    'UI:ShopMenu(Shop.BuildNativeCatalog(stock))', 'UI:SellMenu()',
    'GAME:GivePlayerItem(entry.ItemId, entry.Amount, false)',
    "Recovery.BackupMainSave('shop_purchase')",
    "Recovery.BackupMainSave('shop_sale')",
    "Recovery.BackupMainSave('shop_refresh')",
    'return State.ResetShopRefreshCount()',
    "type(callbacks.Explain) == 'function'", 'callbacks.Explain()')) {
    Assert-Contains $shop $needle 'Native shop contract is incomplete.'
}

foreach ($forbidden in @(
    'math.random', 'GAME.Rand', 'MathUtils.Rand', 'System.Random',
    'pairs(', 'PreparedProvision', 'provision_menu', 'provisions.lua')) {
    if ($shop.IndexOf($forbidden, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
        throw "Native shop contains forbidden legacy/RNG token '$forbidden'."
    }
}

$poolEnd = $shop.IndexOf('Shop.STOCK_SIZE_BY_TIER',
    [StringComparison]::Ordinal)
if ($poolEnd -lt 0) { throw 'Could not isolate stable native shop pools.' }
$poolSource = $shop.Substring(0, $poolEnd)
$poolEntries = [regex]::Matches($poolSource,
    "ItemId = '([a-z0-9_]+)', Amount = ([0-9]+), Price = ([0-9]+)")
if ($poolEntries.Count -ne 24) {
    throw "Expected 24 stable shop candidates, found $($poolEntries.Count)."
}
$poolIds = @($poolEntries | ForEach-Object { $_.Groups[1].Value })
if (@($poolIds | Sort-Object -Unique).Count -ne $poolIds.Count) {
    throw 'Native shop candidate pools contain duplicate item IDs.'
}
foreach ($match in $poolEntries) {
    if ([int]$match.Groups[2].Value -lt 1 -or
        [int]$match.Groups[3].Value -lt 1) {
        throw "Native shop candidate '$($match.Groups[1].Value)' has invalid amount/price."
    }
}
if ([regex]::Matches($shop, '_DATA\.Save\.Rand:Next\(').Count -ne 1) {
    throw 'Native shop generation must perform exactly one save-RNG draw per stock slot.'
}

$refreshStart = $shop.IndexOf('function Shop.Refresh()', [StringComparison]::Ordinal)
$resetStart = $shop.IndexOf('function Shop.ResetRefreshCount()',
    [StringComparison]::Ordinal)
if ($refreshStart -lt 0 -or $resetStart -le $refreshStart) {
    throw 'Could not isolate the native refresh transaction.'
}
$refresh = $shop.Substring($refreshStart, $resetStart - $refreshStart)
Assert-Ordered $refresh @(
    'if GAME:GetPlayerMoney() < price then',
    "return false, 'insufficient_funds', price",
    "Recovery.BackupMainSave('shop_refresh')",
    'GAME:RemoveFromPlayerMoney(price)',
    'local new_stock = Shop.GenerateStock(meta.FacilityLevels.Kecleon - 1)',
    'meta.Shop.Stock = new_stock',
    'meta.Shop.RefreshCount = meta.Shop.RefreshCount + 1',
    'State.ValidateMeta(meta)',
    'GAME:GroundSave()'
) 'Refresh is not backup/debit/RNG/stock/counter/validate/save atomic.'

$purchaseStart = $shop.IndexOf('function Shop.PurchaseSelection(selection)',
    [StringComparison]::Ordinal)
$saleItemStart = $shop.IndexOf('local function sale_item(slot)',
    [StringComparison]::Ordinal)
if ($purchaseStart -lt 0 -or $saleItemStart -le $purchaseStart) {
    throw 'Could not isolate the native purchase transaction.'
}
$purchase = $shop.Substring($purchaseStart, $saleItemStart - $purchaseStart)
Assert-Ordered $purchase @(
    'if GAME:GetPlayerMoney() < quote.Total then',
    "Recovery.BackupMainSave('shop_purchase')",
    'GAME:RemoveFromPlayerMoney(quote.Total)',
    'GAME:GivePlayerItem(entry.ItemId, entry.Amount, false)',
    'table.remove(stock, quote.Indices[position])',
    'State.ValidateMeta(SV.EOTA.Meta)',
    'GAME:GroundSave()'
) 'Purchase is not a persistent backup/debit/grant/stock/save transaction.'

$openRefreshStart = $shop.IndexOf('function Shop.OpenRefresh(callbacks)',
    [StringComparison]::Ordinal)
$openStart = $shop.IndexOf('function Shop.Open(callbacks)',
    [StringComparison]::Ordinal)
if ($openRefreshStart -lt 0 -or $openStart -le $openRefreshStart) {
    throw 'Could not isolate the refresh confirmation flow.'
}
$openRefresh = $shop.Substring($openRefreshStart, $openStart - $openRefreshStart)
Assert-Ordered $openRefresh @(
    'if GAME:GetPlayerMoney() < price then',
    "return false, 'insufficient_funds'",
    'UI:ChoiceMenuYesNo',
    "if not UI:ChoiceResult() then return false, 'cancelled' end",
    'local refreshed, stock, paid = Shop.Refresh()'
) 'Cancellation or insufficient funds could reach the refresh RNG.'

Assert-Contains $state 'Shop = {' 'Schema v4 does not own native shop state.'
Assert-Contains $state 'Stock = copy_stock(State.DEFAULT_SHOP_STOCK)' `
    'Schema v4 does not initialize native stock.'
Assert-Contains $state 'RefreshCount = 0' `
    'Schema v4 does not initialize the refresh counter.'
Assert-Contains $state '#shop.Stock > 12' `
    'Schema v4 does not enforce the native stock ceiling.'
if ($state.IndexOf('#shop.Stock < 1', [StringComparison]::Ordinal) -ge 0) {
    throw 'Schema v4 rejects a legitimately sold-out native shop.'
}
Assert-Contains $run 'State.ResetShopRefreshCount()' `
    'Adventure start does not reset the refresh price.'
Assert-Ordered $run @(
    "Recovery.BackupMainSave('start_campaign_dungeon')",
    'State.ResetShopRefreshCount()',
    'State.ValidateMeta(SV.EOTA.Meta)',
    'GAME:GroundSave()',
    'GAME:EnterDungeon('
) 'Adventure start does not persist the refresh reset before entry.'

Assert-Contains $main "EOTA.Shop = require 'echoes_of_the_abyss.shop'" `
    'Main does not publish the native shop service.'
foreach ($needle in @(
    "local Shop = require 'echoes_of_the_abyss.shop'",
    'function TownHub.ShopCallbacks()',
    "return text('Shop_' .. key, ...)",
    "Dialogue.SetSpeaker('kecleon', alias)",
    "Dialogue.Show('kecleon', 'sales_pitch', 'Shop_Explain_Stock')",
    "Dialogue.Show('kecleon', 'pleased', 'Shop_Explain_Refresh')",
    "Dialogue.Show('kecleon', 'welcome', 'Shop_Explain_Reset')",
    'return Shop.Open(TownHub.ShopCallbacks())')) {
    Assert-Contains $townHub $needle 'Kecleon shop callback integration is incomplete.'
}
if ($townHub.IndexOf('EOTA.ShopCallbacks', [StringComparison]::Ordinal) -ge 0) {
    throw 'Town hub still calls the removed global shop callback placeholder.'
}

$shopResourceKeys = @(
    'Kecleon_Welcome', 'Shop_MenuTitle', 'Shop_Buy', 'Shop_Sell',
    'Shop_Refresh', 'Shop_Explain', 'Shop_Exit', 'Shop_StockEmpty',
    'Shop_InsufficientFunds', 'Shop_BagFull', 'Shop_BuyConfirm',
    'Shop_BuyComplete', 'Shop_BagEmpty', 'Shop_SellConfirm',
    'Shop_SellComplete', 'Shop_RefreshConfirm', 'Shop_RefreshComplete',
    'Shop_Goodbye', 'Shop_Explain_Stock', 'Shop_Explain_Refresh',
    'Shop_Explain_Reset')
$legacyResourceKeys = @(
    'Kecleon_Preparing', 'Kecleon_Menu_Title', 'Provision_Basic',
    'Provision_Recovery', 'Provision_Depths', 'Provision_Locked',
    'Provision_Confirm', 'Provision_Insufficient', 'Provision_Purchased',
    'Provision_Prepared', 'Provision_Cancel_Choice', 'Provision_Keep_Choice',
    'Provision_Cancelled', 'Settlement_Victory', 'Settlement_Death',
    'Settlement_Abandon', 'Settlement_Summary')
foreach ($resource in @('strings.resx', 'strings.de.resx')) {
    $path = Join-Path $resourceRoot $resource
    [xml]$document = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    foreach ($key in $shopResourceKeys) {
        $nodes = @($document.SelectNodes("/root/data[@name='$key']/value"))
        if ($nodes.Count -ne 1 -or
            [string]::IsNullOrWhiteSpace($nodes[0].InnerText)) {
            throw "Native shop resource '$key' must occur once in '$resource'."
        }
        if ($nodes[0].InnerText -match '^\s*Kecleon\s*:') {
            throw "Native shop resource '$key' contains a manual speaker prefix."
        }
    }
    foreach ($key in $legacyResourceKeys) {
        if ($document.SelectSingleNode("/root/data[@name='$key']") -ne $null) {
            throw "Obsolete package/settlement resource '$key' remains in '$resource'."
        }
    }
}

[pscustomobject]@{
    NativeBuyMenu = $true
    NativeSellMenu = $true
    PersistentBagPurchases = $true
    StableFacilityLevelPools = '8/16/24 cumulative candidates; 4/6/8 stock'
    RefreshPrice = '100 + 100 * RefreshCount'
    RefreshRng = '_DATA.Save.Rand only'
    CancelAndInsufficientPreserveRng = $true
    AtomicRefreshOrder = 'backup,debit,stock,counter,validate,save'
    ExplainCallback = $true
    LocalizedShopKeys = "$($shopResourceKeys.Count) x 2"
    PortraitPersonality = $true
    AdventureReset = $true
    LegacyPreparedProvision = $false
    Passed = $true
}
