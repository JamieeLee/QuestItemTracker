-- Newer contract-6 providers can eventually drop RequireContract.
-- A successful named request is sufficient; a refused one never falls back.
local legacy={
  RequireContract=function(version)return version==4 end,
  Quest={GetAllIds=function()return {123}end,objectives=function()return {}end},
}
_G.LibQuestieDB=legacy
local requests=0
_G.GetLibQuestieDB=function(contract,addon)
  requests=requests+1
  assert(contract==6 and addon=='QuestItemTracker','incorrect contract request')
  return nil,'contract refused'
end
local refused={}
assert(loadfile('QuestItemTracker/Core/History.lua'))('QuestItemTracker',refused)
assert(refused.LibQuestieDB==nil,'contract refusal must not fall back to LibQuestieDB global')
assert(refused.questieDBNamedContract==true,'new accessor was not selected')
assert(loadfile('QuestItemTracker/Core/QuestData.lua'))('QuestItemTracker',refused)
assert(refused.api.QuestieDBReady()==false,'refused contract must leave QuestieDB unready')
assert(refused.api.QuestieDBReady()==false,'contract cannot become ready via the old global')
assert(requests==1,'GetLibQuestieDB must be called only once')

-- A valid modern provider need not ship the deprecated RequireContract
-- method or any of the QuestDB/ItemDB/NpcDB/ObjectDB globals.
local modern={Quest={
  GetAllIds=function()return {123}end,objectives=function()return {}end,
},Item={},Npc={},Object={}}
_G.LibQuestieDB,_G.QuestDB,_G.ItemDB,_G.NpcDB,_G.ObjectDB=nil,nil,nil,nil,nil
_G.GetLibQuestieDB=function(contract,addon)
  requests=requests+1
  assert(contract==6 and addon=='QuestItemTracker','incorrect contract request')
  return modern
end
local fresh={}
assert(loadfile('QuestItemTracker/Core/History.lua'))('QuestItemTracker',fresh)
assert(fresh.LibQuestieDB==modern and fresh.questieDBNamedContract==true,
  'new contract library not stored in namespace')
assert(loadfile('QuestItemTracker/Core/QuestData.lua'))('QuestItemTracker',fresh)
assert(fresh.api.QuestieDBReady()==true,'valid contract 6 rejected without legacy API')
assert(requests==2,'named contract must only be requested once per addon initialization')

-- Before 1.1.12, retain and validate the old library contract.
_G.LibQuestieDB=legacy
_G.GetLibQuestieDB=nil
local old={}
assert(loadfile('QuestItemTracker/Core/History.lua'))('QuestItemTracker',old)
assert(old.LibQuestieDB==legacy and old.questieDBNamedContract==false,
  'old QuestieDB library fallback failed')
assert(loadfile('QuestItemTracker/Core/QuestData.lua'))('QuestItemTracker',old)
assert(old.api.QuestieDBReady()==true,'pre-1.1.12 compatibility failed')
print('PASS: QuestieDB named contract 6 (future and current), refusal, legacy fallback')
