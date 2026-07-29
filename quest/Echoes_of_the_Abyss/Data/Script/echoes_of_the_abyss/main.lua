local runtime_ok, runtime_contract = pcall(function()
  return GAME:GetEotaRuntimeContract()
end)
if not runtime_ok or tonumber(runtime_contract) ~= 1 then
  error('[EOTA] incompatible runtime: install PMDO-EOTA for PMDO 0.8.12 ' ..
    'and start the quest with "Play Echoes of the Abyss.cmd"')
end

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
EOTA.Town = require 'echoes_of_the_abyss.town'
EOTA.Facilities = require 'echoes_of_the_abyss.facilities'
EOTA.FacilityUpgradeMenu = require 'echoes_of_the_abyss.facility_upgrade_menu'
EOTA.Defeats = require 'echoes_of_the_abyss.defeats'
EOTA.Boss = require 'echoes_of_the_abyss.boss'
EOTA.Run = require 'echoes_of_the_abyss.run'
EOTA.Hub = require 'echoes_of_the_abyss.hub'
EOTA.FriendAreas = require 'echoes_of_the_abyss.friend_areas'
EOTA.SecretRoutes = require 'echoes_of_the_abyss.secret_routes'
EOTA.AbyssMap = require 'echoes_of_the_abyss.abyss_map'

require 'echoes_of_the_abyss.services.run_service'

if _DIAG.DevMode == true then
  EOTA.GroundGenerator = require 'echoes_of_the_abyss.ground_generator'
  EOTA.Debug = require 'echoes_of_the_abyss.debug'
  EOTA.DevTeamProbe = require 'echoes_of_the_abyss.dev_team_probe'
  require 'echoes_of_the_abyss.services.dev_automation'
end

PrintInfo('[EOTA] main.lua loaded schema=6 mode=persistent_campaign stakes=progress')
