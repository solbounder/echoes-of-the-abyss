local Awakening = {}

Awakening.STATUS_ID = 'eota_awakened'
Awakening.ITEM_ID = 'seed_empowerment'
Awakening.RAYQUAZA_SKILL = 'dragon_ascent'

Awakening.FORMS = {
  charizard = 1,
  alakazam = 1,
  gengar = 1,
  steelix = 1,
  aerodactyl = 1,
  mewtwo = 2,
  houndoom = 1,
  tyranitar = 1,
  sceptile = 1,
  gardevoir = 1,
  gallade = 1,
  sableye = 1,
  mawile = 1,
  medicham = 1,
  manectric = 1,
  camerupt = 1,
  altaria = 1,
  banette = 1,
  absol = 1,
  glalie = 1,
  latias = 1,
  latios = 1,
  rayquaza = 1,
  lopunny = 1,
  lucario = 1,
  kyogre = 1,
  groudon = 1
}

local function form_matches(left, right)
  return left ~= nil and right ~= nil and
    tostring(left.Species) == tostring(right.Species) and
    tonumber(left.Form) == tonumber(right.Form) and
    tostring(left.Skin) == tostring(right.Skin) and
    tostring(left.Gender) == tostring(right.Gender)
end

local function default_skin()
  if RogueEssence ~= nil and RogueEssence.Data ~= nil and
      RogueEssence.Data.DataManager ~= nil then
    return tostring(RogueEssence.Data.DataManager.Instance.DefaultSkin)
  end
  return 'normal'
end

local function learned_skill(character, skill_id)
  if character == nil then return false end
  local skills = character.Skills
  if skills ~= nil and skills.Count ~= nil then
    for slot = 0, skills.Count - 1 do
      local entry = skills[slot]
      local skill = entry ~= nil and (entry.Element or entry) or nil
      if skill ~= nil and tostring(skill.SkillNum) == skill_id then return true end
    end
  end
  local base_skills = character.BaseSkills
  if base_skills ~= nil and base_skills.Count ~= nil then
    for slot = 0, base_skills.Count - 1 do
      if tostring(base_skills[slot].SkillNum) == skill_id then return true end
    end
  end
  return false
end

function Awakening.CanAwaken(character)
  if character == nil or character.BaseForm == nil or
      character.CurrentForm == nil or character.Dead == true then return false end
  return tonumber(character.BaseForm.Form) == 0 and
    tostring(character.BaseForm.Skin) == default_skin() and
    form_matches(character.CurrentForm, character.BaseForm)
end

function Awakening.IsTargetForm(character)
  if character == nil or character.BaseForm == nil or
      character.CurrentForm == nil then return false end
  local species = string.lower(tostring(character.BaseForm.Species))
  local target_form = Awakening.FORMS[species]
  return target_form ~= nil and
    tostring(character.CurrentForm.Species) ==
      tostring(character.BaseForm.Species) and
    tonumber(character.CurrentForm.Form) == target_form and
    tostring(character.CurrentForm.Skin) ==
      tostring(character.BaseForm.Skin) and
    tostring(character.CurrentForm.Gender) ==
      tostring(character.BaseForm.Gender)
end

function Awakening.ResolveTargetForm(character)
  if not Awakening.CanAwaken(character) then return nil end
  local species = string.lower(tostring(character.BaseForm.Species))
  local form = Awakening.FORMS[species]
  if form == nil then return nil end
  if species == 'rayquaza' and
      not learned_skill(character, Awakening.RAYQUAZA_SKILL) then return nil end
  return form
end

function Awakening.ApplyForm(character)
  local target_form = Awakening.ResolveTargetForm(character)
  if target_form == nil then return false end
  character:Transform(RogueEssence.Dungeon.MonsterID(
    tostring(character.BaseForm.Species), target_form,
    tostring(character.BaseForm.Skin), character.BaseForm.Gender))
  return true
end

function Awakening.RestoreForm(character)
  if character == nil or character.BaseForm == nil or
      character.CurrentForm == nil then return false end
  if not Awakening.IsTargetForm(character) then return false end
  character:RestoreForm()
  return true
end

function Awakening.HasLearnedSkill(character, skill_id)
  return learned_skill(character, skill_id)
end

return Awakening
