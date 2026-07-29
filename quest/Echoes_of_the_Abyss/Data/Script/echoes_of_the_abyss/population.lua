local Population = {}

Population.GROUPS = {
  {
    Id = 'Curious', MinDevelopment = 2,
    Members = {
      { Name = 'Visitor_Sentret', Species = 'sentret' },
      { Name = 'Visitor_Rattata', Species = 'rattata' },
      { Name = 'Visitor_Zigzagoon', Species = 'zigzagoon' }
    }
  },
  {
    Id = 'Builders', MinDevelopment = 5,
    Members = {
      { Name = 'Builder_Machop', Species = 'machop' },
      { Name = 'Builder_Geodude', Species = 'geodude' },
      { Name = 'Builder_Diglett', Species = 'diglett' }
    }
  },
  {
    Id = 'Garden', MinDevelopment = 9,
    Members = {
      { Name = 'Garden_Budew', Species = 'budew' },
      { Name = 'Garden_Bellossom', Species = 'bellossom' },
      { Name = 'Garden_Sunflora', Species = 'sunflora' }
    }
  },
  {
    Id = 'Residents', MinDevelopment = 14,
    Members = {
      { Name = 'Resident_Marill', Species = 'marill' },
      { Name = 'Resident_Skitty', Species = 'skitty' },
      { Name = 'Resident_Togetic', Species = 'togetic' }
    }
  }
}

local function valid_development(value)
  return type(value) == 'number' and math.type(value) == 'integer' and value >= 0
end

function Population.VisibleLookup(development_points)
  assert(valid_development(development_points),
    'population development requires a nonnegative whole number')
  local visible = {}
  for _, group in ipairs(Population.GROUPS) do
    local unlocked = development_points >= group.MinDevelopment
    for _, member in ipairs(group.Members) do visible[member.Name] = unlocked end
  end
  return visible
end

function Population.Stage(development_points)
  assert(valid_development(development_points),
    'population development requires a nonnegative whole number')
  local stage = 0
  for index, group in ipairs(Population.GROUPS) do
    if development_points >= group.MinDevelopment then stage = index end
  end
  return stage
end

function Population.ApplyVisualState(meta)
  assert(type(meta) == 'table' and valid_development(meta.TownDevelopmentPoints),
    'population visuals require schema-v5 meta')
  local visible = Population.VisibleLookup(meta.TownDevelopmentPoints)
  local count = 0
  for _, group in ipairs(Population.GROUPS) do
    for _, member in ipairs(group.Members) do
      if visible[member.Name] then
        GROUND:Unhide(member.Name)
        count = count + 1
      else
        GROUND:Hide(member.Name)
      end
    end
  end
  EOTA.PopulationVisualState = visible
  PrintInfo('[EOTA] population_visuals development=' ..
    tostring(meta.TownDevelopmentPoints) .. ' stage=' ..
    tostring(Population.Stage(meta.TownDevelopmentPoints)) ..
    ' visible=' .. tostring(count))
  return visible
end

function Population.VerifyVisualState(map, meta)
  assert(map ~= nil and type(meta) == 'table',
    'population verification requires a map and meta')
  local expected = Population.VisibleLookup(meta.TownDevelopmentPoints)
  for _, group in ipairs(Population.GROUPS) do
    for _, member in ipairs(group.Members) do
      local character = map:GetMapChar(member.Name)
      assert(character ~= nil and character.CurrentForm.Species == member.Species and
        character.EntEnabled == expected[member.Name],
        'ambient population visual state changed for ' .. member.Name)
    end
  end
  return expected
end

return Population
