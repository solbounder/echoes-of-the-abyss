local Awakening = require 'echoes_of_the_abyss.awakening'
local BadStatusStateType = luanet.import_type('PMDC.Dungeon.BadStatusState')

local function is_bad_status(status)
  return status ~= nil and status.StatusStates:Contains(
    luanet.ctype(BadStatusStateType))
end

function STATUS_SCRIPT.EotaAwakeningStatusAdded(owner, owner_char, context, args)
  if context.Target == nil or context.Status == nil then return end
  if tostring(context.Status.ID) == Awakening.STATUS_ID then
    Awakening.ApplyForm(context.Target)
    _DUNGEON:LogMsg(STRINGS:FormatKey(
      'MSG_EOTA_AWAKENING_START', context.Target:GetDisplayName(true)))
  end
end

function STATUS_SCRIPT.EotaAwakeningBadStatusAdded(owner, owner_char, context, args)
  if context.Target == nil or context.Status == nil then return end
  if is_bad_status(context.Status) and
      context.Target:GetStatusEffect(Awakening.STATUS_ID) ~= nil then
    TASK:WaitTask(context.Target:RemoveStatusEffect(Awakening.STATUS_ID, false))
  end
end

function STATUS_SCRIPT.EotaAwakeningStatusRemoved(owner, owner_char, context, args)
  if context.Target == nil or context.Status == nil or
      tostring(context.Status.ID) ~= Awakening.STATUS_ID then return end
  Awakening.RestoreForm(context.Target)
  _DUNGEON:LogMsg(STRINGS:FormatKey(
    'MSG_EOTA_AWAKENING_END', context.Target:GetDisplayName(true)))
end
