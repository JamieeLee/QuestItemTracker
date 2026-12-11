-- QuestieDB contract 6: refusal must not silently use an obsolete global.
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
local ns={}
assert(loadfile('QuestItemTracker/Core/History.lua'))('QuestItemTracker',ns)
assert(ns.LibQuestieDB==nil,'contract refusal must not fall back to LibQuestieDB global')
assert(loadfile('QuestItemTracker/Core/QuestData.lua'))('QuestItemTracker',ns)
local ready=ns.api.QuestieDBReady()
assert(ready==false,'refused contract must leave QuestieDB unready')
assert(ns.api.QuestieDBReady()==false,'contract cannot become ready via the old global')
assert(requests==1,'GetLibQuestieDB should be called only once')

-- Older QuestieDB has no accessor: the legacy object is still supported.
_G.GetLibQuestieDB=nil
local old={}
assert(loadfile('QuestItemTracker/Core/History.lua'))('QuestItemTracker',old)
assert(old.LibQuestieDB==legacy,'old QuestieDB library fallback failed')
assert(loadfile('QuestItemTracker/Core/QuestData.lua'))('QuestItemTracker',old)
assert(old.api.QuestieDBReady()==true,'pre-1.1.12 compatibility failed')
print('PASS: named QuestieDB contract refusal and legacy fallback')
