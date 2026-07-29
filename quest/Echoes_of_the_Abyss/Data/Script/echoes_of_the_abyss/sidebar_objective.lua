local Campaign = require 'echoes_of_the_abyss.campaign'
local IntroState = require 'echoes_of_the_abyss.intro_state'

-- This module deliberately derives every line from native campaign progress.
-- It owns no SavedVar data and never changes campaign state.
local SidebarObjective = {}

local function strings_ready()
  return STRINGS ~= nil and STRINGS.MapStrings ~= nil and
    type(STRINGS.MapStrings['EOTA_SIDEBAR_HEADING']) == 'string' and
    STRINGS.MapStrings['EOTA_SIDEBAR_HEADING'] ~= ''
end

local function text(key, ...)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing sidebar objective resource ' .. tostring(key))
  return STRINGS:Format(value, ...)
end

local function current_zone_id()
  return _ZONE ~= nil and tostring(_ZONE.CurrentZoneID) or ''
end

local function current_floor()
  if _ZONE == nil or _ZONE.CurrentMapID == nil then return nil end
  local map_id = _ZONE.CurrentMapID
  if map_id.ID == nil then return nil end
  -- Map IDs are zero-based while sidebar floors are player-facing.
  local id = tonumber(map_id.ID)
  return id ~= nil and id + 1 or nil
end

function SidebarObjective.Signature()
  if SV == nil or SV.EOTA == nil then return 'unavailable' end
  if not strings_ready() then return 'strings-unavailable' end
  local zone_id = current_zone_id()
  local intro = IntroState.Get()
  local floor = current_floor()
  local target = Campaign.DeepestUnlockedIncomplete()
  local entry = Campaign.Get(zone_id)
  return table.concat({
    tostring(STRINGS:LocaleCode()),
    zone_id,
    tostring(floor or ''),
    tostring(intro.flow_phase),
    tostring(Campaign.CompletedCount()),
    target ~= nil and target.Id or 'complete',
    entry ~= nil and tostring(Campaign.IsBossKnown(entry.Id)) or ''
  }, '|')
end

function SidebarObjective.Refresh()
  if SV == nil or SV.EOTA == nil or not strings_ready() then
    GAME:ClearSidebarObjective()
    return
  end

  local intro = IntroState.Get()
  if intro.flow_phase ~= 'complete' then
    GAME:SetSidebarObjective(text('EOTA_SIDEBAR_HEADING'),
      text('EOTA_SIDEBAR_PROLOGUE'), text('EOTA_SIDEBAR_PROLOGUE_DETAIL'))
    return
  end

  local zone_id = current_zone_id()
  if zone_id == Campaign.HUB_ZONE then
    local target = Campaign.DeepestUnlockedIncomplete()
    if target == nil then
      GAME:SetSidebarObjective(text('EOTA_SIDEBAR_HEADING'),
        text('EOTA_SIDEBAR_CAMPAIGN_COMPLETE'),
        text('EOTA_SIDEBAR_COMPLETION', tostring(Campaign.CompletedCount())))
      return
    end
    GAME:SetSidebarObjective(text('EOTA_SIDEBAR_HEADING'),
      Campaign.ZoneName(target.Id),
      text('EOTA_SIDEBAR_EXPEDITION', tostring(Campaign.NextRecommendedLevel()),
        tostring(Campaign.CompletedCount())))
    return
  end

  local entry = Campaign.Get(zone_id)
  if entry == nil then
    GAME:ClearSidebarObjective()
    return
  end

  local floor = current_floor()
  local primary = Campaign.ZoneName(entry.Id)
  local secondary = text('EOTA_SIDEBAR_FLOOR', tostring(floor or 1))
  if Campaign.IsBossKnown(entry.Id) then
    secondary = secondary .. ' - ' ..
      text('EOTA_SIDEBAR_BOSS', Campaign.BossNames(entry.Id))
  end
  GAME:SetSidebarObjective(text('EOTA_SIDEBAR_HEADING'), primary, secondary)
end

function SidebarObjective.Clear()
  GAME:ClearSidebarObjective()
end

return SidebarObjective
