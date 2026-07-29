require 'origin.common'

local AbyssMap = require 'echoes_of_the_abyss.abyss_map'
local Campaign = require 'echoes_of_the_abyss.campaign'
local FileType = luanet.import_type('System.IO.File')
local GraphicsManager = luanet.import_type(
  'RogueEssence.Content.GraphicsManager')
local eota_abyss_route = {}

local function report_runtime_probe(map)
  if _DIAG.DevMode ~= true or
      System.Environment.GetEnvironmentVariable(
        'EOTA_ABYSS_MAP_RUNTIME_PROBE') ~= '1' then
    return false
  end
  local path = System.Environment.GetEnvironmentVariable(
    'EOTA_ABYSS_MAP_RUNTIME_RESULT')
  assert(path ~= nil and path ~= '',
    'Abyss map runtime probe result path is missing')
  PrintInfo('[EOTA] abyss_map_zoom=' .. tostring(GraphicsManager.Zoom))
  assert(map.AssetName == 'eota_abyss_route' and map.Width == 42 and
    map.Height == 72 and map.ActiveChar ~= nil and
    map:GetMarker('entrance') ~= nil and
    map:GetMarker('abyss_start') ~= nil and AbyssMap.IsZoomedOut(),
    'Abyss map runtime contract is invalid')
  local marker = '[EOTA] abyss_map_runtime_probe map=eota_abyss_route' ..
    ' size=42x72 active_char=player entrance=true abyss_start=true' ..
    ' zoom=x2Far'
  FileType.WriteAllText(path, marker)
  PrintInfo(marker)
  EOTA.AbyssMapRuntimeProbeComplete = true
  return true
end

function eota_abyss_route.Init(map)
  GROUND:RefreshPlayer()
  AbyssMap.BeginView()
  map.EdgeView = RogueEssence.Dungeon.BaseMap.ScrollEdge.Clamp
  AbyssMap.ApplyVisibility(map)
  local marker = map:GetMarker('abyss_start')
  assert(marker ~= nil, 'Abyss map start marker is missing')
  GROUND:TeleportTo(CH('PLAYER'), Campaign.ABYSS_START.X,
    Campaign.ABYSS_START.Y,
    Direction.Down)
  GROUND:Hide('PLAYER')
  report_runtime_probe(map)
end

function eota_abyss_route.Enter(map)
  if EOTA.AbyssMapRuntimeProbeComplete == true then
    if System.Environment.GetEnvironmentVariable(
        'EOTA_ABYSS_MAP_RETURN_PROBE') == '1' then
      AbyssMap.ReturnToHub()
      return
    end
    GAME:WaitFrames(36000)
    return
  end
  GAME:FadeIn(20)
  AbyssMap.RunSelection(map)
end

function eota_abyss_route.Exit(map)
  AbyssMap.RestoreView()
end

function eota_abyss_route.Update(map)
end

function eota_abyss_route.GameSave(map)
  -- Run.Start persists the prepared attempt immediately before EnterDungeon.
  -- Permit that transition save; this map still cannot become a playable
  -- resume location because GameLoad always recovers directly to Echohaven.
end

function eota_abyss_route.GameLoad(map)
  AbyssMap.ReturnToHub()
end

return eota_abyss_route
