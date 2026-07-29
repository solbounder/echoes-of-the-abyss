local EvolutionRules = {}

EvolutionRules.FALLBACK_LEVEL = 30
EvolutionRules.PRICE_FIRST_OF_THREE = 2500
EvolutionRules.PRICE_SINGLE = 5000
EvolutionRules.PRICE_FINAL_OF_THREE = 7500

local function collection_count(values)
  if values == nil then return 0 end
  if type(values) == 'table' then return #values end
  return tonumber(values.Count) or 0
end

local function collection_at(values, zero_index)
  if type(values) == 'table' then return values[zero_index + 1] end
  return values[zero_index]
end

local function detail_type(detail)
  if type(detail) == 'table' then
    return detail.TypeName or detail.Type or ''
  end
  return tostring(detail:GetType().Name)
end

local function get_req(detail, member)
  return detail:GetReq(member, false) == true
end

local function is_hard(detail)
  return detail:IsHardReq() == true
end

function EvolutionRules.Price(source_data, target_data)
  assert(source_data ~= nil and target_data ~= nil,
    'evolution price requires source and target data')
  if tostring(source_data.PromoteFrom or '') ~= '' then
    return EvolutionRules.PRICE_FINAL_OF_THREE
  end
  if collection_count(target_data.Promotions) > 0 then
    return EvolutionRules.PRICE_FIRST_OF_THREE
  end
  return EvolutionRules.PRICE_SINGLE
end

function EvolutionRules.Analyze(member, branch, source_data, get_monster)
  assert(member ~= nil and branch ~= nil and source_data ~= nil,
    'evolution analysis requires member, branch and source data')
  assert(type(get_monster) == 'function',
    'evolution analysis requires a monster lookup')

  local required_level = nil
  local required_items = {}
  local item_details = {}
  local details = branch.Details
  for detail_index = 0, collection_count(details) - 1 do
    local detail = collection_at(details, detail_index)
    if is_hard(detail) then
      if not get_req(detail, member) then return nil end
    else
      local kind = detail_type(detail)
      if kind == 'EvoLevel' then
        required_level = math.max(required_level or 0,
          tonumber(detail.Level) or 0)
      elseif kind == 'EvoItem' then
        local item_id = tostring(detail.ItemNum or '')
        if item_id ~= '' then
          required_items[#required_items + 1] = item_id
          item_details[#item_details + 1] = detail
        end
      end
    end
  end

  if required_level == nil and #required_items == 0 then
    required_level = EvolutionRules.FALLBACK_LEVEL
  end

  local level_ready = required_level == nil or
    tonumber(member.Level) >= required_level
  local items_ready = {}
  local ready = level_ready
  for index = 1, #item_details do
    items_ready[index] = get_req(item_details[index], member)
    ready = ready and items_ready[index]
  end

  local target_data = get_monster(branch.Result)
  assert(target_data ~= nil, 'evolution target data is missing')
  return {
    Branch = branch,
    Result = tostring(branch.Result),
    RequiredLevel = required_level,
    RequiredItems = required_items,
    LevelReady = level_ready,
    ItemsReady = items_ready,
    Ready = ready,
    Price = EvolutionRules.Price(source_data, target_data)
  }
end

function EvolutionRules.BuildOptions(member, source_data, get_monster)
  local options = {}
  local branches = source_data.Promotions
  for branch_index = 0, collection_count(branches) - 1 do
    local branch = collection_at(branches, branch_index)
    local option = EvolutionRules.Analyze(
      member, branch, source_data, get_monster)
    if option ~= nil then options[#options + 1] = option end
  end
  return options
end

function EvolutionRules.GetOptions(member)
  assert(member ~= nil and member.BaseForm ~= nil,
    'evolution options require a valid member')
  local source_data = _DATA:GetMonster(member.BaseForm.Species)
  assert(source_data ~= nil, 'evolution source data is missing')
  return EvolutionRules.BuildOptions(member, source_data,
    function(species) return _DATA:GetMonster(species) end)
end

return EvolutionRules
