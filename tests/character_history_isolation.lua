-- Character-scoped quest, item and event history across independent logins.
local player, realm, activeID, completedID = "First", "Realm", 101, 201
UnitName=function() return player end
GetRealmName=function() return realm end
C_QuestLog={
    GetNumQuestLogEntries=function() return 1 end,
    GetInfo=function() return {questID=activeID,title="Active "..activeID,isHeader=false} end,
    GetQuestObjectives=function() return {} end,
    GetAllCompletedQuestIDs=function() return {completedID} end,
    GetTitleForQuestID=function(id) return "Quest "..id end,
}
-- Exercise actual legacy migration once, not a manually scoped fixture.
QuestItemTrackerDB={
    quests={[99]={questID=99,status="completed"}},
    items={[900]={itemID=900,name="Legacy"}},
    events={{kind="LEGACY",questID=99}},
    settings={showIDs=false},
}
local function login()
    local ns={}
    assert(loadfile("QuestItemTracker/Core/History.lua"))("QuestItemTracker",ns)
    assert(loadfile("QuestItemTracker/Core/QuestData.lua"))("QuestItemTracker",ns)
    ns.api.InitializeCharacterData()
    ns.api.SyncQuestHistory(true)
    return ns
end
local first=login()
first.api.RecordItem(1001,"First item",{[101]={}})
first.api.AddEvent("ACCEPTED",101,"First quest")
local firstData=first.state.CHARACTER_DATA
assert(firstData.quests[99] and firstData.items[900] and #firstData.events==2,
    "legacy history not preserved on first login")
assert(firstData.quests[101].status=="active" and firstData.quests[201].status=="completed")
assert(first.api.IsQuestCompleted(201))
player,activeID,completedID="Second",102,202
local second=login()
local secondData=second.state.CHARACTER_DATA
assert(secondData~=firstData and secondData.quests~=firstData.quests
    and secondData.items~=firstData.items and secondData.events~=firstData.events,
    "characters share history containers")
assert(not secondData.quests[99] and not secondData.quests[101] and not secondData.quests[201]
    and not secondData.items[900] and not secondData.items[1001] and #secondData.events==0,
    "first character history leaked into second character")
assert(not second.api.IsQuestCompleted(201) and second.api.IsQuestCompleted(202),
    "completion snapshot crossed characters")
second.api.RecordItem(1001,"Second item",{[102]={}})
second.api.AddEvent("ACCEPTED",102,"Second quest")
assert(secondData.items[1001].questIDs[102] and not secondData.items[1001].questIDs[101])
assert(firstData.items[1001].name=="First item" and firstData.items[1001].questIDs[101]
    and not firstData.items[1001].questIDs[102],"second character modified first item history")
assert(#firstData.events==2 and #secondData.events==1)
-- Same name on another realm is a different character.
player,realm,activeID,completedID="First","OtherRealm",103,203
local other=login()
assert(not other.state.DB.quests[101] and not other.state.DB.items[1001]
    and #other.state.DB.events==0,"same-name character on another realm inherited history")
player,realm,activeID,completedID="First","Realm",101,201
local again=login()
assert(again.state.CHARACTER_DATA==firstData and again.state.DB.quests==firstData.quests
    and again.state.DB.items==firstData.items and again.state.DB.events==firstData.events,
    "returning login did not restore character history")
assert(not again.state.DB.quests[102] and not again.state.DB.quests[202]
    and not again.state.DB.quests[203] and #again.state.DB.events==2,
    "returning login contains another character's history")
assert(again.state.DB.settings.showIDs==false,"account-wide settings not retained")
print("PASS: isolated character quest, item, event and completion history; one-time legacy migration")
