function SINGLE_CHAR_SCRIPT.EOTA_RecordDefeat(owner, owner_char, context, args)
  if context.User ~= nil then EOTA.Defeats.Record(context.User) end
end

function SINGLE_CHAR_SCRIPT.EOTA_CampaignBossDeath(owner, owner_char, context, args)
  if context.User ~= nil then EOTA.Boss.RecordDeath(context.User) end
end

function SINGLE_CHAR_SCRIPT.EOTA_StoryBossStart(owner, owner_char, context, args)
  if context.User ~= nil then EOTA.Boss.OnStoryMapStart(context.User) end
end
