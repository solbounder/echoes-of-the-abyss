require 'origin.common'

local AbyssMap = require 'echoes_of_the_abyss.abyss_map'
local Campaign = require 'echoes_of_the_abyss.campaign'
local eota_abyss_route = {}

function eota_abyss_route.Init(map)
  GROUND:RefreshPlayer()
  map.EdgeView = RogueEssence.Dungeon.BaseMap.ScrollEdge.Clamp
  AbyssMap.ApplyVisibility(map)
  local marker = map:GetMarker('abyss_start')
  assert(marker ~= nil, 'Abyss map start marker is missing')
  GROUND:TeleportTo(CH('PLAYER'), Campaign.ABYSS_START.X,
    Campaign.ABYSS_START.Y,
    Direction.Down)
  GROUND:Hide('PLAYER')
end

function eota_abyss_route.Enter(map)
  GAME:FadeIn(20)
  AbyssMap.RunSelection(map)
end

function eota_abyss_route.Exit(map)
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
