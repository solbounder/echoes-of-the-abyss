require 'origin.common'

local TeamHouse = require 'echoes_of_the_abyss.team_house'

local eota_team_house = {}

function eota_team_house.Init(map)
  GROUND:RefreshPlayer()
end

function eota_team_house.Enter(map)
  if _DIAG.DevMode == true and
      System.Environment.GetEnvironmentVariable('EOTA_HUB_POLISH_PROBE') == '1' and
      EOTA.HubPolishProbeStage == 1 then
    assert(map.AssetName == 'eota_team_house' and
      map:FindObject('Team_Board') ~= nil and
      map:GetMarker('entrance_south') ~= nil,
      'team house runtime contract changed')
    TeamHouse.ValidateResources('board')
    EOTA.HubPolishProbeStage = 2
    GAME:EnterGroundMap('eota_echohaven', 'entrance_team_house', true)
    return
  end
  GAME:FadeIn(20)
end

function eota_team_house.South_Exit_Touch(obj, activator)
  GAME:FadeOut(false, 20)
  GAME:EnterGroundMap('eota_echohaven', 'entrance_team_house', true)
end

function eota_team_house.Team_Board_Action(obj, activator)
  TeamHouse.Open('board')
end

return eota_team_house
