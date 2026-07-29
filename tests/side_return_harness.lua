PrintInfo = function() end

local stored = nil
local confirmed = 0
package.loaded['echoes_of_the_abyss.campaign'] = {
  HUB_ZONE = 'hub', HUB_MAP = 'map'
}
package.loaded['echoes_of_the_abyss.attempt'] = {
  CaptureSideReturn = function(zone, side, parent, map, entry)
    stored = {
      ZoneId = zone, SideSegment = side, ParentSegment = parent,
      Map = map, Entry = entry
    }
    return true
  end,
  GetSideReturn = function(zone, side)
    if stored ~= nil and stored.ZoneId == zone and
        stored.SideSegment == side then return stored end
    return nil
  end,
  ConfirmSideReturn = function(zone, segment, map)
    if stored ~= nil and stored.ZoneId == zone and
        stored.ParentSegment == segment and stored.Map == map then
      stored = nil
      confirmed = confirmed + 1
      return true
    end
    return false
  end
}
package.loaded['echoes_of_the_abyss.recovery'] = {}
package.loaded['echoes_of_the_abyss.state'] = {}
package.loaded['echoes_of_the_abyss.team'] = {}
package.loaded['echoes_of_the_abyss.facility_contracts'] = {}
package.loaded['echoes_of_the_abyss.experience'] = {}

RogueEssence = { Data = { GameProgress = { ResultType = { Cleared = 1 } } } }
local continued = {}
GAME = {
  ContinueDungeon = function(_, zone, segment, map, entry)
    continued[#continued + 1] = {
      Zone = zone, Segment = segment, Map = map, Entry = entry
    }
  end
}

local Run = require 'echoes_of_the_abyss.run'
local fallback = { Segment = 0, Map = 6, Entry = 0 }
local cases = 0

_ZONE = { CurrentMapID = { Segment = 0, ID = 4 } }
assert(Run.EnterSegment('eota_bramble_woods', 1, 0, fallback))
assert(stored.ParentSegment == 0 and stored.Map == 5)
assert(Run.ExitSegment('eota_bramble_woods',
  RogueEssence.Data.GameProgress.ResultType.Cleared, 1, fallback))
assert(#continued == 1 and continued[1].Zone == 'eota_bramble_woods' and
  continued[1].Segment == 0 and continued[1].Map == 5)
cases = cases + 1

stored = nil
_ZONE = nil
assert(Run.ReturnFromSideSegment('eota_bramble_woods', 1, fallback))
assert(#continued == 2 and continued[2].Segment == 0 and
  continued[2].Map == 6)
cases = cases + 1

stored = {
  ZoneId = 'eota_bramble_woods', SideSegment = 1,
  ParentSegment = 0, Map = 6, Entry = 0
}
assert(Run.EnterSegment('eota_bramble_woods', 0, 6, nil) == false and
  stored == nil and confirmed == 1)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":1,"kind":"side-return-v1","passed":true,"cases":' ..
  tostring(cases) .. '}'
