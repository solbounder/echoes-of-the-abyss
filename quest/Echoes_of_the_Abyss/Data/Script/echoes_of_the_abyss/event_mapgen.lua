local Awakening = require 'echoes_of_the_abyss.awakening'
local SpecialSkills = require 'echoes_of_the_abyss.special_skills'
local Shop = require 'echoes_of_the_abyss.shop'
local DungeonShop = require 'echoes_of_the_abyss.dungeon_shop'

local RandomRoomSpawnStepType =
  luanet.import_type('RogueElements.RandomRoomSpawnStep`2')
local PickerSpawnType =
  luanet.import_type('RogueElements.PickerSpawner`2')
local PresetMultiRandType =
  luanet.import_type('RogueElements.PresetMultiRand`1')
local PresetPickerType =
  luanet.import_type('RogueElements.PresetPicker`1')
local MapItemType = luanet.import_type('RogueEssence.Dungeon.MapItem')
local ScriptGenStepType =
  luanet.import_type('RogueEssence.LevelGen.ScriptGenStep`1')
local ShopStepType = luanet.import_type('PMDC.LevelGen.ShopStep`1')
local ItemThemeNoneType = luanet.import_type('PMDC.LevelGen.ItemThemeNone')
local MobSpawnType = luanet.import_type('RogueEssence.LevelGen.MobSpawn')
local MobSpawnBoostType = luanet.import_type('PMDC.LevelGen.MobSpawnBoost')
local MobSpawnInvType = luanet.import_type('PMDC.LevelGen.MobSpawnInv')
local MobSpawnDiscriminatorType = luanet.import_type('PMDC.LevelGen.MobSpawnDiscriminator')
local MobSpawnInteractableType = luanet.import_type('PMDC.LevelGen.MobSpawnInteractable')
local MobSpawnLuaTableType = luanet.import_type('PMDC.LevelGen.MobSpawnLuaTable')
local BattleScriptEventType = luanet.import_type('RogueEssence.Dungeon.BattleScriptEvent')
local GenderType = luanet.import_type('RogueEssence.Data.Gender')
local MonsterFormDataType = luanet.import_type('PMDC.Data.MonsterFormData')
local RoomFilterComponentType = luanet.import_type('RogueElements.RoomFilterComponent')
local ImmutableRoomType = luanet.import_type('RogueEssence.LevelGen.ImmutableRoom')
local NoEventRoomType = luanet.import_type('PMDC.LevelGen.NoEventRoom')

local function route_hash(route_id)
  local value = 0
  for index = 1, #route_id do
    value = (value * 131 + string.byte(route_id, index)) % 2147483647
  end
  return value
end

local function enqueue_preset_item(context, queue, item_id, priority)
  local item = RogueEssence.Dungeon.MapItem(item_id)
  local preset = LUA_ENGINE:MakeGenericType(
    PresetPickerType, { MapItemType }, { item })
  local multi = LUA_ENGINE:MakeGenericType(
    PresetMultiRandType, { MapItemType }, { preset })
  local picker = LUA_ENGINE:MakeGenericType(
    PickerSpawnType, { context:GetType(), MapItemType }, { multi })
  local placement = LUA_ENGINE:MakeGenericType(
    RandomRoomSpawnStepType, { context:GetType(), MapItemType }, {})
  placement.Spawn = picker
  placement.Filters:Add(PMDC.LevelGen.RoomFilterConnectivity(
    PMDC.LevelGen.ConnectivityRoom.Connectivity.Main))
  queue:Enqueue(priority, placement)
end

function ZONE_GEN_SCRIPT.EotaSpawnEmpowermentSeed(
    zone_context, context, queue, seed, args)
  if _DATA.Save.Rescue ~= nil and _DATA.Save.Rescue.Rescuing then return end
  local regular_floors = tonumber(args.RegularFloors) or 0
  local rate = tonumber(args.RatePerThousand) or 0
  if _DIAG.DevMode == true and
      System.Environment.GetEnvironmentVariable(
        'EOTA_AWAKENING_RUNTIME_PROBE') == '1' then
    rate = 1000
  end
  local route_id = tostring(args.RouteId or zone_context.CurrentZone)
  local floor = tonumber(zone_context.CurrentID) or 0
  if floor < 0 or floor >= regular_floors or rate < 1 then return end

  local roll_seed = ((tonumber(seed) or 0) + route_hash(route_id) +
    floor * 104729) % 2147483647
  local random = RogueElements.ReRandom(roll_seed)
  if random:Next(1000) >= rate then return end

  enqueue_preset_item(context, queue, Awakening.ITEM_ID,
    RogueElements.Priority(5, 2, 1))
  PrintInfo('[EOTA] empowerment_seed_spawned dungeon=' .. route_id ..
    ' floor=' .. tostring(floor + 1))
end

function ZONE_GEN_SCRIPT.EotaSpawnFoodFinderApple(
    zone_context, context, queue, seed, args)
  if _DATA.Save.Rescue ~= nil and _DATA.Save.Rescue.Rescuing then return end
  if not SpecialSkills.TeamHas(_DATA.Save.ActiveTeam, 'food_finder') then
    return
  end
  local regular_floors = tonumber(args.RegularFloors) or 0
  local floor = tonumber(zone_context.CurrentID) or 0
  if floor < 0 or floor >= regular_floors then return end
  local route_id = tostring(args.RouteId or zone_context.CurrentZone)
  local roll_seed = ((tonumber(seed) or 0) + route_hash(route_id) +
    floor * 130363 + 7919) % 2147483647
  local random = RogueElements.ReRandom(roll_seed)
  if random:Next(100) >= 35 then return end
  enqueue_preset_item(context, queue, SpecialSkills.TINY_APPLE,
    RogueElements.Priority(5, 2, 2))
  PrintInfo('[EOTA] food_finder_spawned dungeon=' .. route_id ..
    ' floor=' .. tostring(floor + 1))
end

local function get_shop_mob(keeper)
  -- Lua translation of upstream ZoneInfoHelpers.GetShopMob: level 100,
  -- max stat boosts, held stock, and the native anti-theft interaction.
  local mob = MobSpawnType()
  mob.BaseForm = RogueEssence.Dungeon.MonsterID('kecleon', 0,
    RogueEssence.Data.DataManager.Instance.DefaultSkin, GenderType.Unknown)
  mob.Tactic = 'shopkeeper'
  mob.Level = RogueElements.RandRange(100)
  mob.Intrinsic = 'color_change'
  mob.SpecifiedSkills:Add('synchronoise')
  mob.SpecifiedSkills:Add('bind')
  mob.SpecifiedSkills:Add('screech')
  mob.SpecifiedSkills:Add('thunder_wave')
  local boost = MobSpawnBoostType()
  boost.AtkBonus = MonsterFormDataType.MAX_STAT_BOOST
  boost.DefBonus = MonsterFormDataType.MAX_STAT_BOOST
  boost.SpAtkBonus = MonsterFormDataType.MAX_STAT_BOOST
  boost.SpDefBonus = MonsterFormDataType.MAX_STAT_BOOST
  boost.SpeedBonus = MonsterFormDataType.MAX_STAT_BOOST
  boost.MaxHPBonus = MonsterFormDataType.MAX_STAT_BOOST
  mob.SpawnFeatures:Add(boost)
  local inventory = MobSpawnInvType()
  inventory.MapStartOnly = false
  inventory.Items:Add(RogueEssence.Dungeon.InvItem('xcl_family_kecleon_00'))
  inventory.Items:Add(RogueEssence.Dungeon.InvItem('xcl_family_kecleon_01'))
  inventory.Items:Add(RogueEssence.Dungeon.InvItem('xcl_family_kecleon_04'))
  mob.SpawnFeatures:Add(inventory)
  if keeper then
    mob.SpawnFeatures:Add(MobSpawnDiscriminatorType(0))
    mob.SpawnFeatures:Add(MobSpawnInteractableType(
      BattleScriptEventType('ShopkeeperInteract')))
    mob.SpawnFeatures:Add(MobSpawnLuaTableType('{ Role = "Shopkeeper" }'))
  end
  return mob
end

local function enqueue_dungeon_shop(context, queue, seed, route_id, floor,
    progression_order)
  local tier = DungeonShop.TierForProgression(progression_order)
  local stock = DungeonShop.SelectStock(Shop.GetAvailablePool(tier), tier,
    (tonumber(seed) or 0) + route_hash(route_id) + floor * 65537)
  local shop = LUA_ENGINE:MakeGenericType(ShopStepType, { context:GetType() }, {})
  shop.Personality = 0
  shop.SecurityStatus = 'shop_security'
  local room_filter = RoomFilterComponentType()
  room_filter.Negate = true
  room_filter.Components:Set(ImmutableRoomType())
  room_filter.Components:Set(NoEventRoomType())
  shop.Filters:Add(room_filter)
  for index = 1, #stock do
    local entry = stock[index]
    shop.Items:Add(RogueEssence.Dungeon.MapItem(entry.ItemId, entry.Amount,
      entry.Price), 10)
  end
  shop.ItemThemes:Add(ItemThemeNoneType(100,
    RogueElements.RandRange(#stock, #stock + 1)), 10)
  shop.StartMob = get_shop_mob(true)
  shop.Mobs:Add(get_shop_mob(false), 10)
  -- Match PMDO's native PR_SHOPS placement phase.
  queue:Enqueue(RogueElements.Priority(4, 2), shop)
end

function ZONE_GEN_SCRIPT.EotaSpawnDungeonShop(zone_context, context, queue, seed, args)
  if _DATA.Save.Rescue ~= nil and _DATA.Save.Rescue.Rescuing then return end
  local runtime_probe = _DIAG.DevMode == true and
    System.Environment.GetEnvironmentVariable(
      'EOTA_DUNGEON_SHOP_RUNTIME_PROBE') == '1'
  local level = SV and SV.EOTA and SV.EOTA.Meta and SV.EOTA.Meta.FacilityLevels and
    SV.EOTA.Meta.FacilityLevels.Kecleon
  if runtime_probe then level = 2 end
  if not DungeonShop.IsUnlocked(level) then return end
  local regular_floors = tonumber(args.RegularFloors) or 0
  local floor = tonumber(zone_context.CurrentID) or 0
  local route_id = tostring(args.RouteId or zone_context.CurrentZone)
  local progression_order = tonumber(args.ProgressionOrder or args.RouteOrder) or 1
  if runtime_probe then
    if floor >= 2 and floor < regular_floors then
      enqueue_dungeon_shop(context, queue, seed, route_id, floor,
        progression_order)
      PrintInfo('[EOTA] dungeon_shop_runtime_probe enqueued=true dungeon=' ..
        route_id .. ' floor=' .. tostring(floor + 1))
    end
    return
  end
  local plan = DungeonShop.Plan(seed, route_id, regular_floors)
  for index = 1, #plan do
    if plan[index] == floor then
      enqueue_dungeon_shop(context, queue, seed, route_id, floor,
        progression_order)
      return
    end
  end
end

function ZONE_GEN_SCRIPT.EotaTagSpecialSkillRooms(
    zone_context, context, queue, seed, args)
  local step = LUA_ENGINE:MakeGenericType(
    ScriptGenStepType, { context:GetType() },
    { 'EotaTagSpecialSkillRooms' })
  queue:Enqueue(RogueElements.Priority(15), step)
end

function FLOOR_GEN_SCRIPT.EotaTagSpecialSkillRooms(context, args)
  if context == nil or context.RoomPlan == nil then return end
  for room_index = 0, context.RoomPlan.RoomCount - 1 do
    local draw = context.RoomPlan:GetRoomPlan(room_index).RoomGen.Draw
    for x = draw.X, draw.End.X - 1 do
      for y = draw.Y, draw.End.Y - 1 do
        local loc = RogueElements.Loc(x, y)
        if not context:TileBlocked(loc) then
          context:GetTile(loc).Effect.TileStates:Set(
            RogueEssence.Dungeon.EotaRoomIndexState(room_index))
        end
      end
    end
  end
end
