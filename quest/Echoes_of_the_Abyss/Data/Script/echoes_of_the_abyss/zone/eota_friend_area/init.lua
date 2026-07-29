require 'origin.common'
local eota_friend_area = {}
function eota_friend_area.Init(zone) end
function eota_friend_area.EnterSegment(zone, rescuing, segment_id, map_id) end
function eota_friend_area.ExitSegment(zone, result, rescue, segment_id, map_id) end
function eota_friend_area.Rescued(zone, name, mail) end
return eota_friend_area