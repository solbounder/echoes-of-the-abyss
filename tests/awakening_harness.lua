RogueEssence = {
  Data = { DataManager = { Instance = { DefaultSkin = 'normal' } } },
  Dungeon = {}
}

RogueEssence.Dungeon.MonsterID = function(species, form, skin, gender)
  return { Species = species, Form = form, Skin = skin, Gender = gender }
end

local Awakening = require 'echoes_of_the_abyss.awakening'
local cases = 0

local expected = {
  charizard = 1, alakazam = 1, gengar = 1, steelix = 1, aerodactyl = 1,
  mewtwo = 2, houndoom = 1, tyranitar = 1, sceptile = 1, gardevoir = 1,
  gallade = 1, sableye = 1, mawile = 1, medicham = 1, manectric = 1,
  camerupt = 1, altaria = 1, banette = 1, absol = 1, glalie = 1,
  latias = 1, latios = 1, rayquaza = 1, lopunny = 1, lucario = 1,
  kyogre = 1, groudon = 1
}

local function skill_list(ids)
  local list = { Count = #ids }
  for index = 1, #ids do
    list[index - 1] = { Element = { SkillNum = ids[index] } }
  end
  return list
end

local function character(species, skills)
  local result = {
    Dead = false,
    BaseForm = {
      Species = species, Form = 0, Skin = 'normal', Gender = 'Unknown'
    },
    CurrentForm = {
      Species = species, Form = 0, Skin = 'normal', Gender = 'Unknown'
    },
    Skills = skill_list(skills or {}),
    BaseSkills = skill_list({})
  }
  function result:Transform(form)
    self.TransformCalls = (self.TransformCalls or 0) + 1
    self.CurrentForm = form
  end
  function result:RestoreForm()
    self.RestoreCalls = (self.RestoreCalls or 0) + 1
    self.CurrentForm = {
      Species = self.BaseForm.Species,
      Form = self.BaseForm.Form,
      Skin = self.BaseForm.Skin,
      Gender = self.BaseForm.Gender
    }
  end
  return result
end

for species, target in pairs(expected) do
  local skills = species == 'rayquaza' and { 'dragon_ascent' } or {}
  local subject = character(species, skills)
  assert(Awakening.CanAwaken(subject))
  assert(Awakening.ResolveTargetForm(subject) == target)
  assert(Awakening.ApplyForm(subject))
  assert(subject.CurrentForm.Species == species and
    subject.CurrentForm.Form == target and
    Awakening.IsTargetForm(subject))
  assert(Awakening.RestoreForm(subject))
  assert(subject.CurrentForm.Form == 0 and subject.RestoreCalls == 1)
  cases = cases + 1
end

local rayquaza = character('rayquaza')
assert(Awakening.ResolveTargetForm(rayquaza) == nil)
assert(not Awakening.ApplyForm(rayquaza) and rayquaza.CurrentForm.Form == 0)
cases = cases + 1

local unmapped = character('pikachu')
assert(Awakening.CanAwaken(unmapped))
assert(Awakening.ResolveTargetForm(unmapped) == nil)
assert(not Awakening.ApplyForm(unmapped))
cases = cases + 1

local alternate = character('charizard')
alternate.BaseForm.Form = 2
alternate.CurrentForm.Form = 2
assert(not Awakening.CanAwaken(alternate))
cases = cases + 1

local shiny = character('charizard')
shiny.BaseForm.Skin = 'shiny'
shiny.CurrentForm.Skin = 'shiny'
assert(not Awakening.CanAwaken(shiny))
cases = cases + 1

local foreign = character('charizard')
foreign.CurrentForm.Form = 3
assert(not Awakening.CanAwaken(foreign))
assert(not Awakening.RestoreForm(foreign) and foreign.RestoreCalls == nil)
cases = cases + 1

local dead = character('charizard')
dead.Dead = true
assert(not Awakening.CanAwaken(dead))
cases = cases + 1

local idempotent = character('lucario')
assert(Awakening.ApplyForm(idempotent))
assert(not Awakening.ApplyForm(idempotent))
assert(idempotent.TransformCalls == 1)
assert(Awakening.RestoreForm(idempotent))
assert(not Awakening.RestoreForm(idempotent))
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":1,"kind":"awakening-core-v1",' ..
  '"passed":true,"cases":' .. tostring(cases) .. '}'
