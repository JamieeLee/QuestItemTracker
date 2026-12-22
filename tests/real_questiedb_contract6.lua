-- Real QuestieDB 1.1.16 named-contract-6 and optional contract-7 notification test.
-- Run from inside the QuestieDB checkout using the actual emulator/source.
local client=dofile("emulator/client.lua")
local emulator=dofile("emulator/metadata.lua")
client.install({
  expansion="Forever", faction="Horde", raceName="Orc", raceId=2,
  classFile="WARRIOR", classId=1,
})
local lib=emulator.loadAddon("QuestieDB.toc","QuestieDB")
assert(type(GetLibQuestieDB)=="function",
  "Expected QuestieDB 1.1.13+ to export GetLibQuestieDB")
assert(type(lib)=="table", "Real QuestieDB did not initialize")

-- Remove developer-console shortcuts: production QITF must use its named
-- contracted library, even if QuestieDB eventually removes these globals.
_G.LibQuestieDB,_G.QuestDB,_G.ItemDB,_G.NpcDB,_G.ObjectDB=nil,nil,nil,nil,nil
local ns={}
assert(loadfile("../QuestItemTracker/Core/History.lua"))("QuestItemTracker",ns)
assert(ns.questieDBNamedContract==true and type(ns.LibQuestieDB)=="table",
  "QITF did not acquire the real named QuestieDB contract")
assert(type(ns.LibQuestieDB.Quest)=="table"
    and type(ns.LibQuestieDB.Item)=="table"
    and type(ns.LibQuestieDB.Npc)=="table"
    and type(ns.LibQuestieDB.Object)=="table",
  "Named contract missing entity tables")
assert(loadfile("../QuestItemTracker/Core/QuestData.lua"))("QuestItemTracker",ns)
assert(ns.api.QuestieDBReady()==true,"Real named QuestieDB contract not ready")
local ids=ns.LibQuestieDB.Quest.GetAllIds()
assert(type(ids)=="table" and #ids>=400,
  "Current provider returned implausible Forever quest index")
print("REAL CONTRACT 6 PASS: "..#ids.." quests without deprecated globals")

-- Exercise actual publications from another consumer, not a replacement
-- QuestieDB implementation. Only the WoW frame scheduler is mocked.
assert(lib.contractVersion>=7 and type(ns.LibQuestieDB.RegisterCorrectionsChangedCallback)=="function",
  "Expected the contract-6 view to expose optional contract-7 notifications")
local worker, frames
frames=0
CreateFrame=function()
  frames=frames+1
  local f={scripts={}}
  function f:SetScript(event,callback) self.scripts[event]=callback end
  function f:Show() end
  function f:Hide() end
  worker=f
  return f
end
local function tick()
  assert(worker and worker.scripts.OnUpdate,"Expected pending index work")
  worker.scripts.OnUpdate(worker,0.016)
end
local function drain()
  local ticks=0
  while worker.scripts.OnUpdate do
    ticks=ticks+1
    assert(ticks<10000,"Index rebuild did not terminate")
    tick()
  end
  assert(ns.state.dbIndexReady and not ns.state.dbIndexRunning,"Index did not become authoritative")
end
ns.api.BuildQuestItemIndex()
drain()
local itemID=6948
local questID
for _,id in ipairs(ids) do
  if not (ns.state.itemQuestIndex[itemID] or {})[id] then questID=id; break end
end
assert(questID,"No suitable real quest for the correction test")
local sourceItems={}
for _,id in ipairs(ns.LibQuestieDB.Quest.requiredSourceItems(questID) or {}) do
  sourceItems[#sourceItems+1]=id
end
sourceItems[#sourceItems+1]=itemID
local writer=assert(GetLibQuestieDB(7,"QITFTestPublisher")).GetRegistrar("QITFTestPublisher")
local function publish()
  writer.Set("Quest","QITFIndexProbe",{
    [questID]={[lib.Meta.Quest.keys.requiredSourceItems]=sourceItems},
  })
end
local function withdraw()
  writer.Set("Quest","QITFIndexProbe",nil)
end
local function probe()
  return (ns.state.itemQuestIndex[itemID] or {})[questID]
end
publish()
assert(not ns.state.dbIndexReady and ns.state.dbIndexRunning and next(ns.state.itemQuestIndex)==nil,
  "Actual QuestieDB publication did not immediately invalidate QITF")
drain()
assert(probe() and probe().sources["database source item"],"Published relation missing after rebuild")
withdraw()
tick() -- start a new generation
tick() -- process some, but not all, records
assert(ns.state.dbIndexRunning and ns.state.dbIndexProcessed>0,"Expected an in-flight rebuild")
publish() -- interrupt that generation before it can be marked complete
assert(ns.state.dbIndexProcessed==0 and not ns.state.dbIndexReady,"In-flight index not invalidated")
drain()
assert(probe() and probe().sources["database source item"],"Second publication lost")
withdraw()
drain()
assert(not probe(),"Withdrawn relation remained indexed")
assert(frames==1,"Correction rebuilds must reuse the index worker")
print("REAL CONTRACT 7 PASS: actual publication, in-flight restart and withdrawal")
