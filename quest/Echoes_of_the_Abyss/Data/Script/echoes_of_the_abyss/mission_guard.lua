local Missions = require 'echoes_of_the_abyss.missions'

local MissionGuard = {}

MissionGuard.TILES = {
  stairs_go_up = 'eota_mission_stairs_go_up',
  stairs_go_down = 'eota_mission_stairs_go_down',
  stairs_secret_up = 'eota_mission_stairs_secret_up',
  stairs_secret_down = 'eota_mission_stairs_secret_down',
  stairs_exit_up = 'eota_mission_stairs_exit_up',
  stairs_exit_down = 'eota_mission_stairs_exit_down',
  stairs_back_up = 'eota_mission_stairs_back_up',
  stairs_back_down = 'eota_mission_stairs_back_down'
}

function MissionGuard.Attach(map)
  if map == nil or _ZONE == nil or _ZONE.CurrentMapID == nil or
      SV == nil or SV.EOTA == nil or SV.EOTA.Meta == nil then
    return false, 0
  end
  local map_id = _ZONE.CurrentMapID
  local jobs = Missions.AcceptedAt(tostring(_ZONE.CurrentZoneID),
    tonumber(map_id.Segment), tonumber(map_id.ID) + 1)
  if #jobs == 0 then return false, 0 end

  local replaced = 0
  for x = 0, map.Width - 1 do
    for y = 0, map.Height - 1 do
      local effect = map.Tiles[x][y].Effect
      local replacement = effect ~= nil and
        MissionGuard.TILES[tostring(effect.ID)] or nil
      if replacement ~= nil then
        effect.ID = replacement
        replaced = replaced + 1
      end
    end
  end
  return replaced > 0, replaced
end

return MissionGuard
