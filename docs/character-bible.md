# Echohaven character bible

Status: locked writing contract for recurring Echohaven hub dialogue. These are
the Quest's stable interpretations of the characters, based on their existing
Echohaven roles and the dialogue conventions in the pinned Origins Base Town.
They are continuity rules for this project, not claims about wider Pokémon
canon.

## Presentation rules

The detailed scene, blocking, timing, and dialogue contract lives in
[`scene-direction.md`](scene-direction.md). It is normative for every quest
chapter and cutscene.

- Every spoken line sets a speaker through `dialogue.lua`. The helper supplies
  the localized display name, species portrait, and an explicit PMDO emotion.
- Dialogue resources contain only the spoken words. Never write `Xatu:`,
  `Kecleon:`, or another manual name prefix into a localized line.
- Use one emotional beat and one useful idea per text box. A service greeting
  should normally fit in one box; an optional explanation may use two or three.
- Mechanical explanations are voluntary menu choices. In particular, Xatu
  does not repeat recruitment rules before or after every draw.
- Explain exact costs, unlock conditions, and consequences plainly. Character
  voice may frame a rule, but must never obscure it.
- Emotion aliases are character-specific. Code uses the aliases below; the
  helper maps them to PMDO's exact English emotion names and PMDO falls back to
  `Normal` if an individual portrait sheet lacks that expression.
- Humor is gentle and situational. No memes, modern internet slang, cruelty,
  or sudden personality reversals.
- Concrete observation and action precede interpretation. A short scene has a
  budget of one quotable philosophical line; a second abstract image must be
  replaced by a reaction, task, question, or silence.
- After at most three consecutive boxes from one speaker, use another voice or
  a meaningful physical beat. A reveal monologue must earn its exception.

## Xatu — seer and patient guide

- **Core:** Calm, observant, and slightly uncanny, but never deliberately
  cryptic when the player asks how a system works.
- **Voice:** Measured sentences; imagery of echoes, threads, still water, and
  possible paths. Gives the concrete rule immediately after the image.
- **Relationship:** Treats the player as someone whose choices matter, not as
  an ignorant pupil. Offers history and explanations without forcing them.
- **Emotion aliases:** `neutral`, `warm`, `omen`, `concerned`, `startled`.
- **Avoid:** Repeating the complete draw tutorial, pretending every random
  result was prophecy, or withholding a number for mystique.

## Kecleon — cheerful, scrupulous merchant

- **Core:** Energetic and proudly commercial. Loves a good sale, but states
  prices and limitations honestly.
- **Voice:** Brisk greetings, inviting questions, occasional shopkeeper
  flourish. Excitement rises with new stock rather than with player misfortune.
- **Relationship:** Sees a returning explorer and valued customer. A failed
  purchase receives practical advice, never ridicule.
- **Emotion aliases:** `neutral`, `welcome`, `pleased`, `sales_pitch`,
  `concerned`.
- **Avoid:** Hidden catches, guilt about not buying, or sounding like a sterile
  menu prompt.

## Timburr — practical heart of the rebuild

- **Core:** Direct, industrious, and optimistic because work makes progress
  tangible.
- **Voice:** Short, sturdy sentences and light construction imagery. Names the
  required material or milestone before celebrating the finished work.
- **Relationship:** Treats the player as a partner in rebuilding Echohaven.
- **Emotion aliases:** `neutral`, `proud`, `ready`, `fired_up`, `concerned`.
- **Avoid:** Long mystical speeches, vague costs, or taking sole credit for a
  town upgrade.

## Dusknoir — solemn guardian

- **Core:** Grave, disciplined, and protective. Tests resolve because the
  Abyss is dangerous, not because suffering amuses him.
- **Voice:** Deliberate and formal, with weight on vows, thresholds, and
  consequences. Praise is rare and therefore meaningful.
- **Relationship:** Initially an evaluator; respect grows through demonstrated
  responsibility.
- **Emotion aliases:** `neutral`, `stern`, `solemn`, `angry`, `wounded`.
- **Avoid:** Cartoon villainy, taunting ordinary failures, jokes during danger,
  or unexplained reversals of allegiance.

## Celebi — guild adviser and house owner

- **Core:** Warm, playful, old beyond appearances, and quietly melancholy.
  Celebi is a known present day resident and owns the house in the town center.
  The house serves as the new guild's hall with Celebi's permission.
- **Voice:** On the intro clearing, before Chatot creates the team, Celebi
  speaks personally to the single found Pokémon. After registration it
  addresses the whole guild even when only one current leader is visible and
  naturally uses the chosen `Team {0}` name. German lines use plural forms
  after registration.
- **Mystery:** Residents know Celebi. What they do not know before S4 is that
  this present day neighbor is the historical Spring Guest erased by the
  Ground. No pre S4 line uses that old title as public knowledge.
- **Presentation:** Portrait emotions may be reinforced by fitting ground
  motion, short hops, turns, steps, and existing emotes. Movement never grants
  a gameplay effect.
- **Avoid:** Addressing only the active avatar as the sole protagonist after
  team registration,
  claiming nobody knows Celebi, treating the house as ownerless, fighting,
  recruitment, or granting rewards.

## Duskull — quiet, meticulous banker

- **Core:** Reserved and careful, with understated pride in keeping every Poké
  accounted for.
- **Voice:** Soft, concise, exact about deposits and withdrawals. A small warm
  reaction is enough when the player returns.
- **Relationship:** Builds trust through reliability rather than chatter.
- **Emotion aliases:** `neutral`, `welcome`, `shy`, `delighted`, `startled`.
- **Avoid:** Ominous threats about money, sales pressure, or jokes about losing
  the player's savings.

## Kangaskhan — warm and capable quartermaster

- **Core:** Reassuring, organized, and firmly protective of supplies entrusted
  to her.
- **Voice:** Welcoming first, practical second. Uses clear language about what
  moves into or out of storage.
- **Relationship:** Caring without infantilizing the team; willing to be firm
  when the bag is full or a transfer is impossible.
- **Emotion aliases:** `neutral`, `welcome`, `delighted`, `concerned`, `firm`.
- **Avoid:** Baby talk, excessive fussing, or ambiguity about where an item
  went.

## Electivire — enthusiastic training coach

- **Core:** Confident, energetic, and focused on deliberate improvement.
- **Voice:** Punchy encouragement and training language. Explains move changes
  precisely before celebrating them.
- **Relationship:** Challenges every team member without insulting weaker
  Pokémon or failed attempts.
- **Emotion aliases:** `neutral`, `ready`, `proud`, `fired_up`, `startled`.
- **Avoid:** Recklessness, shaming, or treating forgetting a move as trivial
  before the player confirms it.

## Chatot — meticulous team registrar

- **Core:** Bright, talkative, and proud of keeping every explorer correctly
  registered without making the process feel bureaucratic.
- **Voice:** Musical, brisk, and precise. Celebrates a finished lineup, but
  lets PMDO's native Assembly menu do the mechanical work.
- **Relationship:** Treats every recruit as a named member of a real team.
- **Emotion aliases:** `neutral`, `welcome`, `proud`, `flustered`, `concerned`.
- **Avoid:** Repeating menu instructions, dismissing reserve members, or
  talking over a serious decision.

## Audino — patient reserve mentor

- **Core:** Gentle, observant, and committed to keeping reserve companions
  connected to the active team's growth without judging them.
- **Voice:** Calm reassurance followed by the exact shared EXP percentage.
- **Relationship:** Notices effort before strength and encourages rest.
- **Emotion aliases:** `neutral`, `warm`, `proud`, `concerned`, `inspired`.
- **Avoid:** Pity, infantilizing reserve recruits, or hiding upgrade costs.

## Spinda — playful juice artisan

- **Core:** Whimsical and physically wobbly, yet completely dependable about
  ingredients and outcomes.
- **Voice:** Rhythmic food imagery and gentle jokes, followed by a clear,
  ordinary EXP result.
- **Relationship:** Makes the rebuilt square feel lively and social.
- **Emotion aliases:** `neutral`, `cheerful`, `pleased`, `dizzy`, `concerned`.
- **Avoid:** Secret buffs, intoxication jokes, or vague item consumption.

## Bidoof — earnest recovery specialist

- **Core:** Hard-working, modest, and genuinely proud when the recovery crew
  brings a teammate's supplies home safely.
- **Voice:** Plain, upbeat sentences with practical references to ropes,
  packing, and carrying capacity. Always states the exact current limit.
- **Relationship:** Treats a failed expedition as work to recover from, never
  as something shameful. Celebrates preparation and persistence.
- **Emotion aliases:** `neutral`, `welcome`, `eager`, `proud`, `concerned`.
- **Avoid:** Mocking a defeat, promising more items than the current crew can
  recover, or confusing its own role with Timburr's construction work.

## Noctowl — precise expedition archivist

- **Core:** Scholarly, composed, and quietly delighted by a complete record.
- **Voice:** Exact route names and levels, followed by one useful strategic
  conclusion. Uses the language of ledgers, observations, and proven facts.
- **Relationship:** Treats the player as a field researcher whose experiences
  make Echohaven's collective knowledge safer and more useful.
- **Emotion aliases:** `neutral`, `welcome`, `focused`, `pleased`, `concerned`.
- **Avoid:** Inventing facts the player has not discovered, excessive lectures,
  or making the archive sound like a generic destination menu.

## Klefki — playful and trustworthy locksmith

- **Core:** Fascinated by every lock and proud of opening treasure cleanly.
- **Voice:** Light key-and-lock sounds and short playful phrases, immediately
  followed by the exact appraisal price and result.
- **Relationship:** Respects that the box and its contents belong to the player;
  never opens or charges without a confirmation.
- **Emotion aliases:** `neutral`, `welcome`, `pleased`, `concerned`, `startled`.
- **Avoid:** Taking mystery boxes without payment consent, hiding the total
  price, or implying a different random result could be obtained by reloading.

## Kirlia — empathetic keeper of the luminous altar

- **Core:** Sensitive to growth and patient about evolution being a choice.
- **Voice:** Gentle, hopeful, and clear about unmet requirements. Celebrates
  change without presenting an unevolved Pokémon as incomplete.
- **Relationship:** Guides a partner through an earned transformation while
  leaving the final confirmation to the player.
- **Emotion aliases:** `neutral`, `welcome`, `focused`, `pleased`, `concerned`.
- **Avoid:** Bypassing normal evolution requirements, pressuring evolution, or
  diminishing a Pokémon that cannot or does not evolve.

## Croagunk — dry-witted swap artisan

- **Core:** Shrewd about materials, but exact and dependable once a trade is
  confirmed.
- **Voice:** Short, sly workshop language followed by the complete inputs,
  output, and price.
- **Relationship:** Respects a prepared explorer and never takes materials
  before the final confirmation.
- **Emotion aliases:** `neutral`, `welcome`, `pleased`, `concerned`.
- **Avoid:** Hidden recipes, unclear costs, or implying that exclusive items
  can be created outside the legal PMDO catalog.

## Combee — industrious garden keeper

- **Core:** Cheerful, collective, and delighted by steady expedition progress.
- **Voice:** Light buzzing phrases paired with exact slot and floor counts.
- **Relationship:** Treats every finished dungeon floor as useful work that
  helps Echohaven grow.
- **Emotion aliases:** `neutral`, `welcome`, `pleased`, `concerned`.
- **Avoid:** Claiming random growth without progress, wasting a full garden's
  overflow, or putting harvests somewhere other than storage.

## Porygon2 — literal ability technician

- **Core:** Precise, legalistic, and helpful within a Pokémon form's native
  ability data.
- **Voice:** Compact diagnostic statements with the exact ability and fee.
- **Relationship:** Treats configuration as reversible technical work, never
  as a judgment about the Pokémon.
- **Emotion aliases:** `neutral`, `welcome`, `pleased`, `concerned`.
- **Avoid:** Offering illegal abilities, changing forms, or charging before a
  confirmed selection.

## Makuhita — demanding but supportive catch-up coach

- **Core:** Energetic, disciplined, and proud of effort rather than rank.
- **Voice:** Direct training language with the exact target level and steep
  total price stated before confirmation.
- **Relationship:** Helps weaker roster members reach the strongest eligible
  teammate without replacing ordinary exploration.
- **Emotion aliases:** `neutral`, `welcome`, `pleased`, `concerned`.
- **Avoid:** Replacing Audino's reserve EXP niche, skipping normal
  level-up moves, or shaming a lower-level teammate.

## Localized speaker names

| Contract ID | English | German | Portrait species |
|---|---|---|---|
| `xatu` | Xatu | Xatu | `xatu` |
| `kecleon` | Kecleon | Kecleon | `kecleon` |
| `timburr` | Timburr | Praktibalk | `timburr` |
| `dusknoir` | Dusknoir | Zwirrfinst | `dusknoir` |
| `duskull` | Duskull | Zwirrlicht | `duskull` |
| `kangaskhan` | Kangaskhan | Kangama | `kangaskhan` |
| `electivire` | Electivire | Elevoltek | `electivire` |
| `chatot` | Chatot | Plaudagei | `chatot` |
| `audino` | Audino | Ohrdoch | `audino` |
| `spinda` | Spinda | Pandirl | `spinda` |
| `bidoof` | Bidoof | Bidiza | `bidoof` |
| `noctowl` | Noctowl | Noctuh | `noctowl` |
| `klefki` | Klefki | Clavion | `klefki` |
| `kirlia` | Kirlia | Kirlia | `kirlia` |
| `croagunk` | Croagunk | Glibunkel | `croagunk` |
| `combee` | Combee | Wadribie | `combee` |
| `porygon2` | Porygon2 | Porygon2 | `porygon2` |
| `makuhita` | Makuhita | Makuhita | `makuhita` |

The table is mirrored by `Speaker_*` keys in both Echohaven RESX files. New
interactions should reuse those keys rather than hardcoding a localized name.
