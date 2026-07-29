require 'origin.common'

local Intro = require 'echoes_of_the_abyss.intro'

local eota_intro_clearing = {}

function eota_intro_clearing.Init(map)
  assert(map ~= nil and map.AssetName == 'eota_intro_clearing',
    'intro clearing loaded the wrong ground asset')
  assert(CH('eota_intro_celebi') ~= nil,
    'intro clearing is missing its provisional Celebi actor')
  GROUND:RefreshPlayer()
end

function eota_intro_clearing.Enter(map)
  Intro.EnterClearing('Enter')
end

function eota_intro_clearing.GameLoad(map)
  if Intro.ClearingGameLoadNeedsDeferral() then
    Intro.DeferClearingGameLoad()
  end
end

function eota_intro_clearing.Update(map, time)
  if Intro.ConsumeClearingGameLoadDeferral() then
    Intro.EnterClearing('GameLoadDeferred')
  end
end

return eota_intro_clearing
