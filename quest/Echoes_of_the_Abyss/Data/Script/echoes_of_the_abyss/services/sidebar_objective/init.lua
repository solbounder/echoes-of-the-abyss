require 'origin.services.baseservice'

local SidebarObjective = require 'echoes_of_the_abyss.sidebar_objective'

local SidebarObjectiveService = Class('EotaSidebarObjectiveService', BaseService)

function SidebarObjectiveService:initialize()
  BaseService.initialize(self)
  self.signature = nil
  self.update_ticks = 0
end

function SidebarObjectiveService:Refresh()
  local signature = SidebarObjective.Signature()
  if signature == self.signature then return end
  self.signature = signature
  SidebarObjective.Refresh()
end

function SidebarObjectiveService:OnDeinit()
  SidebarObjective.Clear()
end

function SidebarObjectiveService:Subscribe(mediator)
  mediator:Subscribe('EotaSidebarObjectiveService', EngineServiceEvents.Deinit,
    function() self:OnDeinit() end)
  mediator:Subscribe('EotaSidebarObjectiveService', EngineServiceEvents.LoadSavedData,
    function() self.signature = nil; self:Refresh() end)
  mediator:Subscribe('EotaSidebarObjectiveService', EngineServiceEvents.DungeonMapInit,
    function() self.signature = nil; self:Refresh() end)
  mediator:Subscribe('EotaSidebarObjectiveService', EngineServiceEvents.DungeonFloorExit,
    function() self.signature = nil end)
  mediator:Subscribe('EotaSidebarObjectiveService', EngineServiceEvents.Update,
    function()
      self.update_ticks = (self.update_ticks + 1) % 30
      if self.update_ticks == 0 then self:Refresh() end
    end)
end

SCRIPT:AddService('EotaSidebarObjectiveService', SidebarObjectiveService:new())
return SidebarObjectiveService
