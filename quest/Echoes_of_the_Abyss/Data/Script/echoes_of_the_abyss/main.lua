local runtime_ok, runtime_contract = pcall(function()
  return GAME:GetEotaRuntimeContract()
end)
local runtime_version = runtime_ok and tonumber(runtime_contract) or nil
local android_check_ok, is_android = pcall(function()
  return System.OperatingSystem.IsAndroid()
end)
is_android = android_check_ok and is_android == true
local generator_path = System.Environment.GetEnvironmentVariable(
  'EOTA_GENERATE_ECHOHAVEN_GROUND')
local generator_compatibility = _DIAG.DevMode == true and
  generator_path ~= nil and generator_path ~= '' and
  runtime_version == nil
if runtime_version ~= 3 and not generator_compatibility then
  error('[EOTA] incompatible runtime: install PMDO-EOTA for PMDO 0.8.12 ' ..
    'and start the quest with "Play Echoes of the Abyss.cmd"')
end
local sidebar_supported = runtime_version == 3 and not is_android

EOTA = EOTA or {}

EOTA.State = require 'echoes_of_the_abyss.state'
EOTA.StoryState = require 'echoes_of_the_abyss.story_state'
EOTA.IntroState = require 'echoes_of_the_abyss.intro_state'
EOTA.Story = require 'echoes_of_the_abyss.story'
EOTA.Attempt = require 'echoes_of_the_abyss.attempt'
EOTA.Campaign = require 'echoes_of_the_abyss.campaign'
EOTA.Construction = require 'echoes_of_the_abyss.construction'
EOTA.Dialogue = require 'echoes_of_the_abyss.dialogue'
EOTA.Export = require 'echoes_of_the_abyss.export'
EOTA.Recovery = require 'echoes_of_the_abyss.recovery'
EOTA.Salvage = require 'echoes_of_the_abyss.salvage'
EOTA.Population = require 'echoes_of_the_abyss.population'
EOTA.PopulationDialogue = require 'echoes_of_the_abyss.population_dialogue'
EOTA.Shop = require 'echoes_of_the_abyss.shop'
EOTA.Team = require 'echoes_of_the_abyss.team'
EOTA.TeamHouse = require 'echoes_of_the_abyss.team_house'
EOTA.TownHub = require 'echoes_of_the_abyss.town_hub'
EOTA.SettlementJournal = require 'echoes_of_the_abyss.settlement_journal'
EOTA.Recruitment = require 'echoes_of_the_abyss.recruitment'
EOTA.RecruitmentCatalog = require 'echoes_of_the_abyss.recruitment_catalog'
EOTA.RecruitmentMenu = require 'echoes_of_the_abyss.recruitment_menu'
EOTA.RitualAssets = require 'echoes_of_the_abyss.ritual_assets'
EOTA.Ritual = require 'echoes_of_the_abyss.ritual'
EOTA.Town = require 'echoes_of_the_abyss.town'
EOTA.Facilities = require 'echoes_of_the_abyss.facilities'
EOTA.FacilityUpgradeMenu = require 'echoes_of_the_abyss.facility_upgrade_menu'
EOTA.Defeats = require 'echoes_of_the_abyss.defeats'
EOTA.Boss = require 'echoes_of_the_abyss.boss'
EOTA.Run = require 'echoes_of_the_abyss.run'
EOTA.Hub = require 'echoes_of_the_abyss.hub'
EOTA.FriendAreas = require 'echoes_of_the_abyss.friend_areas'
EOTA.SecretRoutes = require 'echoes_of_the_abyss.secret_routes'
EOTA.Missions = require 'echoes_of_the_abyss.missions'
EOTA.LevelCap = require 'echoes_of_the_abyss.level_cap'
EOTA.Experience = require 'echoes_of_the_abyss.experience'
EOTA.CombatRules = require 'echoes_of_the_abyss.combat_rules'
EOTA.SpecialSkills = require 'echoes_of_the_abyss.special_skills'
EOTA.SpecialSkillEffects =
  require 'echoes_of_the_abyss.special_skill_effects'
EOTA.AbyssMap = require 'echoes_of_the_abyss.abyss_map'
EOTA.Awakening = require 'echoes_of_the_abyss.awakening'

require 'echoes_of_the_abyss.services.run_service'
require 'echoes_of_the_abyss.services.mission_menu'
require 'echoes_of_the_abyss.services.iq_menu'
if sidebar_supported then
  EOTA.SidebarObjective = require 'echoes_of_the_abyss.sidebar_objective'
  require 'echoes_of_the_abyss.services.sidebar_objective'
end
require 'echoes_of_the_abyss.mission_events'

if _DIAG.DevMode == true then
  EOTA.GroundGenerator = require 'echoes_of_the_abyss.ground_generator'
  EOTA.ResonanceGenerator =
    require 'echoes_of_the_abyss.resonance_generator'
  EOTA.Debug = require 'echoes_of_the_abyss.debug'
  EOTA.DevTeamProbe = require 'echoes_of_the_abyss.dev_team_probe'
  require 'echoes_of_the_abyss.services.dev_automation'
end

PrintInfo('[EOTA] main.lua loaded schema=11 mode=persistent_campaign stakes=progress')
