local State = require 'echoes_of_the_abyss.state'
local Recovery = require 'echoes_of_the_abyss.recovery'
local Campaign = require 'echoes_of_the_abyss.campaign'

local Team = {}

Team.MAX_ACTIVE = 4
Team.START_LEVEL = 5
Team.STARTERS = { 'phantump', 'numel', 'wimpod' }

local function species_of(character)
  return tostring(character.BaseForm.Species)
end

local function active_species()
  local result = {}
  local players = _DATA.Save.ActiveTeam.Players
  for index = 0, players.Count - 1 do result[#result + 1] = species_of(players[index]) end
  return result
end

local function all_characters()
  local result = {}
  local roster = _DATA.Save.ActiveTeam
  for index = 0, roster.Players.Count - 1 do result[#result + 1] = roster.Players[index] end
  for index = 0, roster.Assembly.Count - 1 do result[#result + 1] = roster.Assembly[index] end
  return result
end

function Team.GetRosterCharacters()
  return all_characters()
end

function Team.GetRosterSpecies()
  local result = {}
  for _, character in ipairs(all_characters()) do
    result[#result + 1] = species_of(character)
  end
  table.sort(result)
  return result
end

local function find_by_species(characters)
  local result = {}
  for index = 1, #characters do
    local species = species_of(characters[index])
    if result[species] == nil then result[species] = characters[index] end
  end
  return result
end

local function unlocked_lookup()
  local unlocked = {}
  for index = 1, #SV.EOTA.Meta.UnlockedSpecies do
    unlocked[SV.EOTA.Meta.UnlockedSpecies[index]] = true
  end
  return unlocked
end

function Team.EnsureStarters()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(_DATA ~= nil and _DATA.Save ~= nil, 'starter reconciliation requires a save')
  local characters = all_characters()
  local changed = false
  for index = 1, #characters do
    local character = characters[index]
    if string.lower(tostring(character.Nickname)) ==
        string.lower(species_of(character)) then
      character.Nickname = ''
      changed = true
    end
  end
  -- Starter candidates are choices, not free reserve members.  Existing
  -- rosters are intentionally preserved; only the fresh selection path below
  -- creates a starter.
  return changed
end

function Team.CountSpecies(species)
  local count = 0
  for _, character in ipairs(all_characters()) do
    if species_of(character) == species then count = count + 1 end
  end
  return count
end

function Team.MaterializeRecruit(species)
  assert(type(species) == 'string' and string.match(species, '^[a-z0-9_]+$') ~= nil,
    'invalid recruited species')
  if Team.CountSpecies(species) > 0 then return false end
  local roster = _DATA.Save.ActiveTeam
  local monster_id = RogueEssence.Dungeon.MonsterID(
    species, 0, 'normal', Gender.Unknown)
  local level = math.max(5, math.min(100, Campaign.RecruitmentLevel()))
  local character = roster:CreatePlayer(
    _DATA.Save.Rand, monster_id, level, '', _DATA.Start.Personality)
  character.Nickname = ''
  roster.Assembly:Add(character)
  PrintInfo('[EOTA] recruit_materialized species=' .. species ..
    ' destination=assembly level=' .. tostring(level))
  return true, character
end

function Team.SelectInitialStarter(species)
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(SV.EOTA.Meta.StarterSelectionCompleted == false,
    'initial starter has already been selected')
  local allowed = false
  for index = 1, #Team.STARTERS do
    if Team.STARTERS[index] == species then allowed = true end
  end
  assert(allowed, 'invalid initial starter ' .. tostring(species))
  local roster = _DATA.Save.ActiveTeam
  Recovery.BackupMainSave('select_initial_starter')
  local monster_id = RogueEssence.Dungeon.MonsterID(
    species, 0, 'normal', Gender.Unknown)
  local selected = roster:CreatePlayer(
    _DATA.Save.Rand, monster_id, Team.START_LEVEL, '', _DATA.Start.Personality)
  selected.Nickname = ''
  selected.IsFounder = true
  roster.Players:Clear()
  roster.Assembly:Clear()
  roster.Players:Add(selected)
  roster.LeaderIndex = 0
  SV.EOTA.Meta.StarterSelectionCompleted = true
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  if GROUND ~= nil then GROUND:RefreshPlayer() end
  PrintInfo('[EOTA] initial_starter_selected species=' .. species ..
    ' level=' .. tostring(Team.START_LEVEL) .. ' active=1 assembly=0')
  return selected
end

function Team.GetSelection()
  local species = active_species()
  assert(#species >= 1 and #species <= Team.MAX_ACTIVE,
    'active team must contain one to four members')
  return species[1], species
end

function Team.CommitSelection(leader, members)
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(type(leader) == 'string' and type(members) == 'table',
    'team selection requires a leader and member list')
  assert(#members >= 1 and #members <= Team.MAX_ACTIVE,
    'team selection must contain one to four members')
  local unlocked = unlocked_lookup()
  local requested = {}
  local leader_found = false
  for index = 1, #members do
    local species = members[index]
    assert(type(species) == 'string' and unlocked[species] == true,
      'team member is not unlocked: ' .. tostring(species))
    assert(requested[species] == nil, 'team selection contains duplicate species')
    requested[species] = true
    if species == leader then leader_found = true end
  end
  assert(leader_found, 'team leader must be an active member')

  local characters = all_characters()
  local by_species = find_by_species(characters)
  for species in pairs(requested) do
    assert(by_species[species] ~= nil, 'unlocked species has no roster character: ' .. species)
  end

  local ordered_species = { leader }
  for index = 1, #members do
    if members[index] ~= leader then ordered_species[#ordered_species + 1] = members[index] end
  end
  Recovery.BackupMainSave('commit_team_selection')
  local roster = _DATA.Save.ActiveTeam
  roster.Players:Clear()
  roster.Assembly:Clear()
  local selected_characters = {}
  for index = 1, #ordered_species do
    local character = by_species[ordered_species[index]]
    roster.Players:Add(character)
    selected_characters[character] = true
  end
  for index = 1, #characters do
    local character = characters[index]
    if selected_characters[character] ~= true then roster.Assembly:Add(character) end
  end
  roster.LeaderIndex = 0
  if GROUND ~= nil then
    GROUND:RefreshPlayer()
  end
  PrintInfo('[EOTA] team_committed leader=' .. leader ..
    ' members=' .. table.concat(ordered_species, ','))
  return leader, ordered_species
end

function Team.OpenAssembly()
  local ok, err = State.Ensure()
  assert(ok, err)
  Team.EnsureStarters()
  assert(_DATA.Save.ActiveTeam.Players.Count >= 1,
    'the assembly requires at least one active member')
  Recovery.BackupMainSave('open_native_assembly')
  local before = {}
  for _, character in ipairs(all_characters()) do
    before[species_of(character)] = character
  end
  SOUND:PlaySE('Menu/Skip')
  UI:AssemblyMenu({
    SearchLabel = STRINGS.MapStrings['Team_Search'],
    ClearSearchLabel = STRINGS.MapStrings['Team_Search_Clear'],
    FavoritesOnlyLabel = STRINGS.MapStrings['Team_Favorites_Only'],
    ShowAllLabel = STRINGS.MapStrings['Team_Show_All'],
    SearchTitle = STRINGS.MapStrings['Team_Search_Title'],
    ReleaseReward = 500,
    ReleaseRewardMessage = STRINGS.MapStrings['Team_Release_Reward']
  })
  UI:WaitForChoice()
  local changed = UI:ChoiceResult() == true
  assert(_DATA.Save.ActiveTeam.Players.Count >= 1 and
    _DATA.Save.ActiveTeam.Players.Count <= Team.MAX_ACTIVE,
    'native assembly returned an invalid active team size')
  local after = {}
  for _, character in ipairs(all_characters()) do
    after[species_of(character)] = true
  end
  local released = {}
  for species, character in pairs(before) do
    if after[species] ~= true then
      assert(character.IsFounder ~= true and character.IsFavorite ~= true,
        'the native assembly released a protected team member')
      released[#released + 1] = species
    end
  end
  table.sort(released)
  if #released > 0 then changed = true end
  if changed then
    if GROUND ~= nil then GROUND:RefreshPlayer() end
    GAME:GroundSave()
    PrintInfo('[EOTA] native_assembly_saved size=' ..
      tostring(_DATA.Save.ActiveTeam.Players.Count) .. ' leader=' ..
      species_of(_DATA.Save.ActiveTeam.Leader) .. ' released=' ..
      tostring(#released) .. ' reward=' .. tostring(500 * #released))
  end
  return changed
end

return Team
