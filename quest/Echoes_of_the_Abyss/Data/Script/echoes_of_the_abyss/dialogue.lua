local Dialogue = {}

-- These are PMDO emotion names, not localized player-facing strings.  PMDO
-- falls back to Normal when a portrait sheet does not provide a requested
-- expression.
Dialogue.EMOTIONS = {
  Normal = 'Normal',
  Happy = 'Happy',
  Pain = 'Pain',
  Angry = 'Angry',
  Worried = 'Worried',
  Sad = 'Sad',
  Determined = 'Determined',
  Joyous = 'Joyous',
  Inspired = 'Inspired',
  Surprised = 'Surprised',
  Sigh = 'Sigh'
}

Dialogue.SPEAKERS = {
  xatu = {
    NameKey = 'Speaker_Xatu', Species = 'xatu', Form = 0, Skin = 'normal',
    DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', warm = 'Happy', omen = 'Inspired',
      concerned = 'Worried', startled = 'Surprised'
    }
  },
  kecleon = {
    NameKey = 'Speaker_Kecleon', Species = 'kecleon', Form = 0, Skin = 'normal',
    DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Joyous', pleased = 'Happy',
      sales_pitch = 'Inspired', concerned = 'Worried'
    }
  },
  timburr = {
    NameKey = 'Speaker_Timburr', Species = 'timburr', Form = 0, Skin = 'normal',
    DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', proud = 'Happy', ready = 'Determined',
      fired_up = 'Inspired', concerned = 'Worried'
    }
  },
  dusknoir = {
    NameKey = 'Speaker_Dusknoir', Species = 'dusknoir', Form = 0, Skin = 'normal',
    DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', stern = 'Determined', solemn = 'Sigh',
      angry = 'Angry', wounded = 'Pain'
    }
  },
  duskull = {
    NameKey = 'Speaker_Duskull', Species = 'duskull', Form = 0, Skin = 'normal',
    DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Happy', shy = 'Worried',
      delighted = 'Joyous', startled = 'Surprised'
    }
  },
  kangaskhan = {
    NameKey = 'Speaker_Kangaskhan', Species = 'kangaskhan', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Happy', delighted = 'Joyous',
      concerned = 'Worried', firm = 'Determined'
    }
  },
  electivire = {
    NameKey = 'Speaker_Electivire', Species = 'electivire', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', ready = 'Determined', proud = 'Happy',
      fired_up = 'Inspired', startled = 'Surprised'
    }
  },
  chatot = {
    NameKey = 'Speaker_Chatot', Species = 'chatot', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Joyous', proud = 'Happy',
      flustered = 'Surprised', concerned = 'Worried'
    }
  },
  audino = {
    NameKey = 'Speaker_Audino', Species = 'audino', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', warm = 'Happy', proud = 'Joyous',
      concerned = 'Worried', inspired = 'Inspired'
    }
  },
  spinda = {
    NameKey = 'Speaker_Spinda', Species = 'spinda', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', cheerful = 'Joyous', pleased = 'Happy',
      dizzy = 'Surprised', concerned = 'Worried'
    }
  },
  bidoof = {
    NameKey = 'Speaker_Bidoof', Species = 'bidoof', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Happy', eager = 'Joyous',
      proud = 'Determined', concerned = 'Worried'
    }
  },
  noctowl = {
    NameKey = 'Speaker_Noctowl', Species = 'noctowl', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Happy', focused = 'Determined',
      pleased = 'Joyous', concerned = 'Worried'
    }
  },
  klefki = {
    NameKey = 'Speaker_Klefki', Species = 'klefki', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Happy', pleased = 'Joyous',
      concerned = 'Worried', startled = 'Surprised'
    }
  },
  kirlia = {
    NameKey = 'Speaker_Kirlia', Species = 'kirlia', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Happy', focused = 'Inspired',
      pleased = 'Joyous', concerned = 'Worried'
    }
  },
  croagunk = {
    NameKey = 'Speaker_Croagunk', Species = 'croagunk', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Happy', pleased = 'Joyous',
      concerned = 'Worried'
    }
  },
  combee = {
    NameKey = 'Speaker_Combee', Species = 'combee', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Happy', pleased = 'Joyous',
      concerned = 'Worried'
    }
  },
  porygon2 = {
    NameKey = 'Speaker_Porygon2', Species = 'porygon2', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Inspired', pleased = 'Happy',
      concerned = 'Worried'
    }
  },
  makuhita = {
    NameKey = 'Speaker_Makuhita', Species = 'makuhita', Form = 0,
    Skin = 'normal', DefaultEmotion = 'neutral',
    Emotions = {
      neutral = 'Normal', welcome = 'Determined', pleased = 'Joyous',
      concerned = 'Worried'
    }
  }
}

Dialogue.TEXT_KEYS = {
  'TownGuide_Menu_Title',
  'TownGuide_Menu_Overview',
  'TownGuide_Menu_Team',
  'TownGuide_Menu_Expeditions',
  'TownGuide_Menu_Facilities',
  'TownGuide_Onboarding_Prompt',
  'TownGuide_Overview',
  'TownGuide_Team',
  'TownGuide_Expeditions',
  'TownGuide_Facilities',
  'Xatu_Recruitment_Welcome',
  'Xatu_Recruitment_Explanation',
  'Xatu_Recruitment_Affinity_Short',
  'Xatu_Recruitment_Guarantee',
  'Xatu_Recruitment_Goodbye'
}

local function resource(key)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing localized dialogue resource ' .. tostring(key))
  return value
end

local function speaker(id)
  local definition = Dialogue.SPEAKERS[id]
  assert(definition ~= nil, 'unknown Echohaven speaker ' .. tostring(id))
  return definition
end

local function emotion(definition, alias)
  local selected = alias or definition.DefaultEmotion
  local name = definition.Emotions[selected]
  assert(name ~= nil, 'unsupported emotion alias ' .. tostring(selected))
  assert(Dialogue.EMOTIONS[name] == name,
    'speaker emotion is not a supported PMDO emotion: ' .. tostring(name))
  return name
end

function Dialogue.ValidateResources()
  for _, definition in pairs(Dialogue.SPEAKERS) do
    resource(definition.NameKey)
    for _, name in pairs(definition.Emotions) do
      assert(Dialogue.EMOTIONS[name] == name,
        'invalid PMDO emotion in speaker contract: ' .. tostring(name))
    end
  end
  for index = 1, #Dialogue.TEXT_KEYS do resource(Dialogue.TEXT_KEYS[index]) end
  return true
end

function Dialogue.SetSpeaker(id, emotion_alias, reverse)
  local definition = speaker(id)
  local name = STRINGS:Format(resource(definition.NameKey))
  UI:SetSpeaker(name, true, definition.Species, definition.Form,
    definition.Skin, Gender.Unknown)
  UI:SetSpeakerEmotion(emotion(definition, emotion_alias), reverse == true)
  return definition
end

function Dialogue.Format(key, ...)
  return STRINGS:Format(resource(key), ...)
end

function Dialogue.Show(id, emotion_alias, key, ...)
  Dialogue.SetSpeaker(id, emotion_alias, false)
  UI:WaitShowDialogue(Dialogue.Format(key, ...))
end

function Dialogue.Narrate(key, ...)
  UI:ResetSpeaker(false)
  UI:WaitShowDialogue(Dialogue.Format(key, ...))
end

function Dialogue.Reset()
  UI:ResetSpeaker()
end

return Dialogue
