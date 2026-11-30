-- Integration: run the *actual* QuestieDB Forever Source-mode addon
-- using QuestieDB's own offline WoW client emulator and corrected database.
-- Invoked from the QuestieDB checkout directory on Lua 5.1:
--   lua5.1 ../tests/real_questiedb.lua
-- Never replace real QuestDB/ItemDB with fabricated source records.
-- Keep the persona definitions and CI enumeration in one place.
-- A fresh emulator per test persona makes corrections and gates realistic.
local personas={
    ["orc-warrior"]={faction="Horde",raceName="Orc",raceId=2,classFile="WARRIOR",classId=1},
    ["human-warrior"]={faction="Alliance",raceName="Human",raceId=1,classFile="WARRIOR",classId=1},
    ["troll-mage"]={faction="Horde",raceName="Troll",raceId=8,classFile="MAGE",classId=8},
    ["gnome-mage"]={faction="Alliance",raceName="Gnome",raceId=7,classFile="MAGE",classId=8},
    ["tauren-druid"]={faction="Horde",raceName="Tauren",raceId=6,classFile="DRUID",classId=11},
    ["nightelf-druid"]={faction="Alliance",raceName="NightElf",raceId=4,classFile="DRUID",classId=11},
    ["undead-warlock"]={faction="Horde",raceName="Undead",raceId=5,classFile="WARLOCK",classId=9},
    ["dwarf-paladin"]={faction="Alliance",raceName="Dwarf",raceId=3,classFile="PALADIN",classId=2},
    -- Additional synthetic profiles exercise every supported class bit.
    ["orc-hunter"]={faction="Horde",raceName="Orc",raceId=2,classFile="HUNTER",classId=3},
    ["human-rogue"]={faction="Alliance",raceName="Human",raceId=1,classFile="ROGUE",classId=4},
    ["undead-priest"]={faction="Horde",raceName="Undead",raceId=5,classFile="PRIEST",classId=5},
    ["human-deathknight"]={faction="Alliance",raceName="Human",raceId=1,classFile="DEATHKNIGHT",classId=6},
    ["tauren-shaman"]={faction="Horde",raceName="Tauren",raceId=6,classFile="SHAMAN",classId=7},
    ["dwarf-monk"]={faction="Alliance",raceName="Dwarf",raceId=3,classFile="MONK",classId=10},
    -- Synthetic character combination only: exercise Forever's high-bit race encoding.
    ["skyborne-horde"]={faction="Horde",raceName="Skyborne",raceId=96,classFile="WARRIOR",classId=1},
    ["skyborne-alliance"]={faction="Alliance",raceName="Skyborne",raceId=95,classFile="WARRIOR",classId=1},
}
if arg and arg[1]=="--list-personas" then
    local names={}
    for name in pairs(personas) do names[#names+1]=name end
    table.sort(names)
    for _,name in ipairs(names) do print(name) end
    return
end
local client = dofile("emulator/client.lua")
local emulator = dofile("emulator/metadata.lua")
local personaName=os.getenv("QIT_TEST_PERSONA") or "orc-warrior"
local persona=assert(personas[personaName],"unknown character test persona: "..personaName)
local faction=persona.faction
persona.expansion="Forever"
client.install(persona)
local lib = emulator.loadAddon("QuestieDB.toc","QuestieDB")
assert(lib.RequireContract(4), "real QuestieDB must support QITF contract 4")
assert(type(QuestDB)=="table" and type(ItemDB)=="table"
    and type(NpcDB)=="table", "real QuestieDB did not publish entity globals")
local ids=QuestDB.GetAllIds()
assert(type(ids)=="table" and #ids>=400,"real Forever DB unexpectedly has under 400 quests")

-- Only the client shell (not the database) is mocked: quest history,
-- completion flags and WoW frames are player state, not canonical quest data.
local completed = {}
C_QuestLog = {
    IsQuestFlaggedCompleted=function(id) return completed[id] == true end,
    IsRepeatableQuest=function() return false end,
    IsQuestReplayable=function() return false end,
}
QuestItemTrackerDB={legacyCharacterDataMigrated=true,
    characters={["TestRealm::QuestieDBTester"]={quests={},events={},items={}}}}
local worker
CreateFrame=function()
    local f={scripts={}}
    function f:Show()self.visible=true end
    function f:Hide()self.visible=false end
    function f:SetScript(event,callback) self.scripts[event]=callback end
    worker=f
    return f
end
local ns={}
assert(loadfile("../QuestItemTracker/Core/History.lua"))("QuestItemTracker",ns)
ns.api.InitializeCharacterData()
assert(loadfile("../QuestItemTracker/Core/QuestData.lua"))("QuestItemTracker",ns)
assert(ns.api.QuestieDBReady(),"QITF rejected genuine QuestieDB")
ns.api.BuildQuestItemIndex()
assert(worker and worker.scripts.OnUpdate,"QITF failed to start its normal 40-quest index worker")
local ticks=0
while worker.scripts.OnUpdate do
    ticks=ticks+1
    assert(ticks<10000,"QITF real DB index failed to terminate")
    worker.scripts.OnUpdate(worker,0.016)
end
assert(ns.state.dbIndexReady and not ns.state.dbIndexRunning,
    "real DB indexing did not finish")
assert(ns.state.dbIndexProcessed==#ids,
    "index did not visit every QuestieDB quest record")

-- Independent schema walk. Compare each item's full reverse association
-- against the QITF index. This catches missed / extra relationships and
-- unexpected shapes from actual Forever corrections and records.
local expected={}
local sourceCounts={}
local function add(itemID,questID,source)
    itemID=tonumber(itemID)
    if not itemID or itemID<=0 then return end
    local item=expected[itemID]
    if not item then item={};expected[itemID]=item end
    local quest=item[questID]
    if not quest then quest={};item[questID]=quest end
    quest[source]=true
    sourceCounts[source]=(sourceCounts[source] or 0)+1
end
local questWithItems={}
for _,qid in ipairs(ids) do
    local objectives=QuestDB.objectives(qid)
    if type(objectives)=="table" then
        if type(objectives[3])=="table" then
            for _,o in ipairs(objectives[3]) do
                if type(o)=="table" then
                    add(o[1],qid,"database objective")
                    assert(o[3]==nil or type(o[3])=="number",
                        "unexpected item objective icon field on quest "..qid)
                end
            end
        end
        if type(objectives[6])=="table" then
            for _,o in ipairs(objectives[6]) do
                if type(o)=="table" then add(o[3],qid,"database spell item") end
            end
        end
    end
    local needed=QuestDB.requiredSourceItems(qid)
    if type(needed)=="table" then
        for _,itemID in ipairs(needed) do add(itemID,qid,"database source item") end
    end
    add(QuestDB.sourceItemId(qid),qid,"database provided item")
    local started=QuestDB.startedBy(qid)
    if type(started)=="table" and type(started[3])=="table" then
        for _,itemID in ipairs(started[3]) do add(itemID,qid,"database quest starter") end
    end
    local extras=QuestDB.extraObjectives(qid)
    if type(extras)=="table" then
        for _,e in ipairs(extras) do
            local refs=type(e)=="table" and e[5] or nil
            if type(refs)=="table" then
                for _,reference in ipairs(refs) do
                    if type(reference)=="table" and reference[1]=="item" then
                        add(reference[2],qid,"database event item reference")
                    end
                end
            end
        end
    end
end
local itemCount,links,relations=0,0,0
for itemID,quests in pairs(expected) do
    itemCount=itemCount+1
    local indexed=ns.state.itemQuestIndex[itemID]
    assert(type(indexed)=="table","missing indexed real item "..itemID)
    for qid,sources in pairs(quests) do
        links=links+1
        local entry=indexed[qid]
        assert(entry and entry.sources,
            ("missing real DB link: item %s, quest %s"):format(itemID,qid))
        for src in pairs(sources) do
            assert(entry.sources[src],
                ("missing source %s, item %s, quest %s"):format(src,itemID,qid))
            relations=relations+1
        end
        assert(entry.required==nil,
            ("DB icon or item relation became a quantity: item %s quest %s"):format(itemID,qid))
        for source in pairs(entry.sources) do
            assert(sources[source],
                ("phantom source %s, item %s, quest %s"):format(source,itemID,qid))
        end
    end
end
for itemID,quests in pairs(ns.state.itemQuestIndex) do
    assert(expected[itemID], "unexpected indexed item "..tostring(itemID))
    for qid in pairs(quests) do
        assert(expected[itemID][qid],
            ("phantom quest link: item %s, quest %s"):format(itemID,qid))
    end
end
assert(itemCount>=400 and links>=400,"real DB index lacks sufficient quest-item records")

-- Simulated progress over real records: exercise decisions using ACTUAL
-- item->quest relationships and real repeatable flags. No action is taken.
local itemIDs={}
for itemID in pairs(expected) do itemIDs[#itemIDs+1]=itemID end
table.sort(itemIDs)
local scenarios=0
local cases=0
local target=#itemIDs -- test every real quest-associated item, not just a sample
for n=1,target do
    local itemID=itemIDs[1+math.floor((n-1)*#itemIDs/target)]
    local quests=ns.state.itemQuestIndex[itemID]
    local activeQuest
    for qid,entry in pairs(quests) do
        if not ns.api.IsInformationalOnly(entry)
            and not ns.api.IsQuestStarterOnly(entry) then
            activeQuest=qid
            break
        end
    end
    if activeQuest then
        cases=cases+1
        ns.state.DB.quests={}
        completed={}
        local decision=select(3,ns.api.AssessItemRetention(
            quests,{[activeQuest]={questID=activeQuest}}))
        assert(decision=="needed",
            ("real item %s quest %s not NEEDED when active: %s"):format(
                itemID,activeQuest,tostring(decision)))
        scenarios=scenarios+1
        decision=select(3,ns.api.AssessItemRetention(quests,{}))
        assert(decision~="delete",
            "real quest item marked SAFE TO DELETE while quests remain unfinished: "..itemID)
        scenarios=scenarios+1
        for qid in pairs(quests) do completed[qid]=true end
        decision=select(3,ns.api.AssessItemRetention(quests,{}))
        assert(decision~="needed",
            "real quest item remained NEEDED with no active quests: "..itemID)
        scenarios=scenarios+1
    end
end
assert(cases>=3000,"too few real quest-item state fixtures: "..cases)

-- Positive and negative completion decisions on every real indexed item.
-- Derive expected outcomes from the raw schema walk, not QITF's helpers.
local deletionCases,repeatableCases,reviewCases=0,0,0
local repeatableProbe
for _,itemID in ipairs(itemIDs) do
    local raw=expected[itemID]
    local confirmed,repeatable,eventOnly=false,false,false
    completed={}
    for qid,sources in pairs(raw) do
        completed[qid]=true
        local requirement=sources["database objective"] or sources["database spell item"]
            or sources["database source item"] or sources["database provided item"]
            or sources["database quest starter"]
        if requirement then
            confirmed=true
            local flags=QuestDB.specialFlags(qid)
            if type(flags)=="number" and flags%2==1 then repeatable=true end
        elseif sources["database event item reference"] then
            eventOnly=true
        end
    end
    local decision=select(3,ns.api.AssessItemRetention(ns.state.itemQuestIndex[itemID],{}))
    local expectedDecision=repeatable and "keep" or eventOnly and "review"
        or confirmed and "delete" or "unknown"
    assert(decision==expectedDecision,("real completed-item retention mismatch: item %s expected %s got %s")
        :format(itemID,expectedDecision,tostring(decision)))
    if expectedDecision=="delete" then
        deletionCases=deletionCases+1
        repeatableProbe=repeatableProbe or itemID
    elseif expectedDecision=="keep" then repeatableCases=repeatableCases+1
    elseif expectedDecision=="review" then reviewCases=reviewCases+1 end
end
-- The pinned data may have no standalone event-review completion fixture;
-- any that exist are checked above, and mock regressions cover that state.
assert(deletionCases>0 and repeatableCases>0,
    ("real completion oracle lacks deletion or repeatable fixtures: delete=%d keep=%d review=%d")
        :format(deletionCases,repeatableCases,reviewCases))
-- Client repeatable/replayable signals must independently protect a real
-- completed requirement even when the database does not flag it repeatable.
local probe=assert(repeatableProbe)
local probeQuests=ns.state.itemQuestIndex[probe]
local probeQuest
completed={}
for qid in pairs(probeQuests) do
    completed[qid]=true
    probeQuest=qid
end
for _,method in ipairs({"IsRepeatableQuest","IsQuestReplayable"}) do
    local original=C_QuestLog[method]
    C_QuestLog[method]=function(id) return id==probeQuest end
    assert(select(3,ns.api.AssessItemRetention(probeQuests,{}))=="keep",
        "real completed item not protected by client "..method)
    C_QuestLog[method]=original
end
print(("PASS: real completion oracle: %d delete, %d repeatable keep, %d event review; client repeatable signals verified")
    :format(deletionCases,repeatableCases,reviewCases))

-- Item-side relations are a distinct API surface. Candidate hints alone
-- are not requirements; direct starters and qualified reward provenance
-- must remain available even when the quest-side index omits them.
local starters,starterDisagreements,hints,uncorroborated,rewards=0,0,0,0,0
local allItems=assert(ItemDB.GetAllIds(),"real item IDs unavailable")
assert(#allItems>=itemCount,"real item enumeration unexpectedly small")
for _,itemID in ipairs(allItems) do
    local raw=expected[itemID] or {}
    local candidates,fastExpected={},{}
    local related=ItemDB.relatedQuests(itemID)
    if type(related)=="table" then
        for _,qid in ipairs(related) do
            qid=tonumber(qid)
            if qid and qid>0 and not candidates[qid] then
                candidates[qid]=true
                hints=hints+1
                if not raw[qid] then uncorroborated=uncorroborated+1 end
            end
        end
    end
    local starter=tonumber(ItemDB.startQuest(itemID))
    if starter and starter>0 then
        starters=starters+1
        candidates[starter]=true
        if not raw[starter] or not raw[starter]["database quest starter"] then
            starterDisagreements=starterDisagreements+1
        end
    else starter=nil end
    for qid in pairs(candidates) do
        if raw[qid] then
            fastExpected[qid]={}
            for source in pairs(raw[qid]) do fastExpected[qid][source]=true end
        end
    end
    if starter then
        fastExpected[starter]=fastExpected[starter] or {}
        fastExpected[starter]["database quest starter"]=true
    end
    if next(candidates) then
        local actual=ns.api.LookupItemDuringIndex(itemID,{}) or {}
        for qid,sources in pairs(fastExpected) do
            assert(actual[qid],"missing real item-side candidate: "..itemID.."/"..qid)
            for source in pairs(sources) do
                assert(actual[qid].sources[source],"missing real item-side source: "..itemID.."/"..qid.."/"..source)
            end
        end
        for qid,entry in pairs(actual) do
            assert(fastExpected[qid],"uncorroborated item hint became a quest match: "..itemID.."/"..qid)
            for source in pairs(entry.sources) do
                assert(fastExpected[qid][source],"unexpected item-side source: "..itemID.."/"..qid.."/"..source)
            end
        end
    end
    local rewardExpected={}
    local class,subclass=ItemDB.class(itemID),ItemDB.subClass(itemID)
    if tonumber(class)==12 or (tonumber(class)==15 and tonumber(subclass)==0) then
        local origins=ItemDB.questRewards(itemID)
        if type(origins)=="table" then
            for _,qid in ipairs(origins) do
                qid=tonumber(qid)
                local title=qid and QuestDB.name(qid)
                if qid and qid>0 and type(title)=="string" and title~="" then
                    rewardExpected[qid]=true
                    rewards=rewards+1
                end
            end
        end
    end
    local actualRewards={}
    ns.api.AddRewardProvenance(itemID,actualRewards)
    for qid in pairs(rewardExpected) do
        assert(actualRewards[qid] and actualRewards[qid].sources["database quest reward"],
            "missing real reward provenance: "..itemID.."/"..qid)
    end
    for qid,entry in pairs(actualRewards) do
        assert(rewardExpected[qid],"unexpected real reward provenance: "..itemID.."/"..qid)
        assert(select(3,ns.api.AssessItemRetention({[qid]=entry},{}))=="reward",
            "reward provenance became a required item: "..itemID.."/"..qid)
    end
end
assert(starters>0 and hints>0 and rewards>0,"real item-side fixture coverage unexpectedly empty")
print(("PASS: real item-side oracle: %d starters (%d quest-side disagreements), %d hints (%d uncorroborated), %d reward origins")
    :format(starters,starterDisagreements,hints,uncorroborated,rewards))
-- Real Forever race AND class masks: verify the character's own gates,
-- not merely whether some race on their faction could accept the quest.
ns.api.GetItemIDFromLink=function() return nil end
assert(loadfile("../QuestItemTracker/Core/Settings.lua"))("QuestItemTracker",ns)
local visible=ns.api.QuestMatchesPlayerEligibility
local _, _, raceID=UnitRace("player")
local _, classFile=UnitClass("player")
local coveredClassBits={}
for _,profile in pairs(personas) do
    coveredClassBits[2^(profile.classId-1)]=true
end
for class,mask in pairs(lib.Enum.classKeys) do
    -- Ignore NONE and aggregate masks; every individual class bit needs a persona.
    if type(mask)=="number" and mask>0 then
        local bit=1
        while bit<mask do bit=bit*2 end
        if bit==mask then
            assert(coveredClassBits[mask],"missing real-data class persona: "..class)
        end
    end
end
local raceMask=lib.Enum.raceMaskById[raceID]
-- WoW uses DEATHKNIGHT; QuestieDB spells its enum DEATH_KNIGHT.
local classMask=lib.Enum.classKeys[classFile=="DEATHKNIGHT" and "DEATH_KNIGHT" or classFile]
assert(classMask==2^(persona.classId-1),"real class enum disagrees with character class ID")
assert(type(raceMask)=="number" and type(classMask)=="number",
    "QuestieDB did not expose the current player's exact race/class masks")
-- Independent bit test for a single power-of-two mask (including >32-bit races).
local function HasPlayerBit(required, playerBit)
    return type(required)~="number" or required<=0
        or math.floor(required/playerBit)%2==1
end
local exclusive,eligible,neutral,accepted=0,0,0,0
for _,qid in ipairs(ids) do
    local raceRequired=QuestDB.requiredRaces(qid)
    local classRequired=QuestDB.requiredClasses(qid)
    local expected=HasPlayerBit(raceRequired,raceMask)
        and HasPlayerBit(classRequired,classMask)
    local allowed=visible(qid,{})
    assert(allowed==expected,
        "real race/class eligibility mismatch on quest "..qid
            .." for "..faction.." "..classFile)
    if (raceRequired==0 or raceRequired==nil)
        and (classRequired==0 or classRequired==nil) then
        assert(allowed, "unrestricted quest hidden: "..qid)
        neutral=neutral+1
    elseif allowed then
        eligible=eligible+1
    else
        exclusive=exclusive+1
        assert(visible(qid,{[qid]={questID=qid}}),
            "accepted ineligible quest was hidden: "..qid)
        accepted=accepted+1
    end
end
-- Uncommon Forever races have fewer race-specific quest records; require
-- actual eligible data, without inventing an arbitrary 100-quest minimum.
local minEligible=persona.raceId>=95 and 1 or 10
assert(exclusive>=100 and eligible>=minEligible and neutral>=100,
    "insufficient real race/class coverage for "..personaName
        ..": eligible="..eligible.." excluded="..exclusive.." neutral="..neutral)

print(("REAL QUESTIEDB PASS: %d total Forever quests indexed in %d worker ticks; "
    .."%d item IDs, %d quest links, %d relation records; %d real-item "
    .."progress fixtures, %d simulated player states; %s persona: "
    .."%d ineligible, %d eligible, %d unrestricted, %d accepted overrides"):format(
    #ids,ticks,itemCount,links,relations,cases,scenarios,
    personaName,exclusive,eligible,neutral,accepted))
