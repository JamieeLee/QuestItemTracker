-- Real QuestieDB 1.1.13 named-contract-6 smoke test.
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
