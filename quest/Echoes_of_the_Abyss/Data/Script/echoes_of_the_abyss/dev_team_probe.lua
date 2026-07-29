local Team = require 'echoes_of_the_abyss.team'
local FileType = luanet.import_type('System.IO.File')
local GroundSceneType = luanet.import_type('RogueEssence.Ground.GroundScene')

-- Dev-only runtime contract probe for persistent party selection.  It is
-- loaded only from main.lua's DevMode branch and never changes release saves.
local Probe = {}

local function mode()
  local value = System.Environment.GetEnvironmentVariable('EOTA_TEAM_HOUSE_PROBE')
  if value == 'begin' or value == 'resume' or value == 'verify' then return value end
  return nil
end

local function species_of(character)
  return tostring(character.BaseForm.Species)
end

local function focused_species()
  local focused = GroundSceneType.Instance.FocusedCharacter
  assert(focused ~= nil, 'team probe requires a focused Ground character')
  return tostring(focused.CurrentForm.Species)
end

local function assert_selection(leader, expected, assembly_count)
  local actual_leader, members = Team.GetSelection()
  assert(actual_leader == leader and #members == #expected,
    'active selection size or leader changed')
  for index = 1, #expected do
    assert(members[index] == expected[index],
      'active selection order changed')
  end
  assert(species_of(_DATA.Save.ActiveTeam.Leader) == leader and
    focused_species() == leader and
    _DATA.Save.ActiveTeam.Assembly.Count == assembly_count,
    'leader avatar or Assembly split changed')
  for _, character in ipairs(Team.GetRosterCharacters()) do
    assert(tostring(character.Nickname) == '',
      'fresh starter unexpectedly received an explicit nickname')
  end
end

local function write_result(value)
  local path = System.Environment.GetEnvironmentVariable('EOTA_TEAM_HOUSE_RESULT')
  assert(path ~= nil and path ~= '', 'team probe result path is missing')
  FileType.WriteAllText(path, value)
  PrintInfo(value)
end

function Probe.Run(source)
  local current = mode()
  if current == nil or EOTA.DevTeamProbeCompleted == current then return false end
  EOTA.DevTeamProbeCompleted = current
  assert(EOTA.EchohavenGroundObjectsVerified == true,
    'team probe requires verified production hub entities')
  EOTA.TeamHouse.ValidateResources()
  EOTA.TownHub.ValidateResources()

  if current == 'begin' then
    assert(source == 'Enter', 'begin probe must use first Ground entry')
    assert(Team.MaterializeRecruit('numel') == true and
      Team.MaterializeRecruit('wimpod') == true,
      'team probe could not materialize two explicit recruits')
    Team.CommitSelection('numel', { 'numel', 'phantump', 'wimpod' })
    assert_selection('numel', { 'numel', 'phantump', 'wimpod' }, 0)
    GAME:GroundSave()
    write_result('[EOTA] team_house_probe_result mode=begin leader=numel' ..
      ' active=3 assembly=0 avatar=numel saved=true')
  elseif current == 'resume' then
    assert(source == 'GameLoad', 'resume probe must use saved Ground load')
    assert_selection('numel', { 'numel', 'phantump', 'wimpod' }, 0)
    Team.CommitSelection('wimpod', { 'wimpod' })
    assert_selection('wimpod', { 'wimpod' }, 2)
    GAME:GroundSave()
    write_result('[EOTA] team_house_probe_result mode=resume leader=wimpod' ..
      ' active=1 assembly=2 avatar=wimpod saved=true')
  else
    assert(source == 'GameLoad', 'verify probe must use saved Ground load')
    assert_selection('wimpod', { 'wimpod' }, 2)
    write_result('[EOTA] team_house_probe_result mode=verify leader=wimpod' ..
      ' active=1 assembly=2 avatar=wimpod saved=false')
  end
  return true
end

return Probe
