require 'origin.common'
local StoryState = require 'echoes_of_the_abyss.story_state'
local StoryRuntimeProbe = require 'echoes_of_the_abyss.story_runtime_probe'

local eota_post_office = {}

local function say(character_name, key)
  local speaker = CH(character_name)
  if speaker ~= nil then UI:SetSpeaker(speaker) else UI:ResetSpeaker() end
  UI:WaitShowDialogue(STRINGS:Format(STRINGS.MapStrings[key]))
end

local function say_phase(character_name)
  local phase = StoryState.CampaignPhase()
  if phase < 1 then return false end
  say(character_name, 'CampaignPhase_' .. character_name .. '_' ..
    tostring(math.min(phase, 4)))
  return true
end

function eota_post_office.Init(map)
  GROUND:RefreshPlayer()
end

function eota_post_office.Enter(map)
  if _DIAG.DevMode == true and
      System.Environment.GetEnvironmentVariable('EOTA_HUB_POLISH_PROBE') == '1' and
      EOTA.HubPolishProbeStage == 3 then
    assert(map.AssetName == 'eota_post_office' and
      map:FindObject('Pelipper_Clerk_Service') ~= nil and
      map:FindObject('Pelipper_Courier_Service') ~= nil and
      CH('Pelipper_Clerk') ~= nil and CH('Pelipper_Courier') ~= nil and
      map:GetMarker('entrance_south') ~= nil,
      'Pelipper Station runtime contract changed')
    EOTA.HubPolishProbeStage = 4
    GAME:EnterGroundMap('eota_echohaven', 'entrance_post_office', true)
    return
  end
  GAME:FadeIn(20)
  if StoryRuntimeProbe.RenderPostOffice() then return end
end

function eota_post_office.South_Exit_Touch(obj, activator)
  GAME:FadeOut(false, 20)
  GAME:EnterGroundMap('eota_echohaven', 'entrance_post_office', true)
end

function eota_post_office.Pelipper_Clerk_Service_Action(obj, activator)
  say_phase('Pelipper_Clerk')
  say('Pelipper_Clerk', 'Pelipper_Clerk_Dialogue')
end

function eota_post_office.Pelipper_Courier_Service_Action(obj, activator)
  say_phase('Pelipper_Courier')
  say('Pelipper_Courier', 'Pelipper_Courier_Dialogue')
end

return eota_post_office
