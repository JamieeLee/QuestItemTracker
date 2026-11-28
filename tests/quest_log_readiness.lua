-- Regression: missing/partial quest-log snapshots are not evidence of abandonment.
local state='missing'
local completedIDs={}
local records={
 [100]={questID=100,title='Keep active',status='active'},
 [200]={questID=200,title='Also active',status='active'},
}
QuestItemTrackerDB={legacyCharacterDataMigrated=true,characters={['Realm::Tester']={quests=records,events={},items={}}}}
UnitName=function()return 'Tester' end
GetRealmName=function()return 'Realm' end
C_QuestLog={
 GetNumQuestLogEntries=function()
  if state=='missing' then error('Quest log not ready') end
  if state=='badcount' then return 'NaN' end
  if state=='overflow' then return math.huge end
  if state=='partial' or state=='noid' or state=='badid'
    or state=='fractionalid' or state=='header' then return 2 end
  if state=='empty' then return 0 end
  return 1
 end,
 GetInfo=function(i)
  if state=='partial' and i==2 then return nil end
  if (state=='partial' or state=='noid' or state=='badid'
      or state=='fractionalid' or state=='header') and i==1 then
    return {questID=100,title='Keep active',isHeader=false}
  end
  if state=='noid' and i==2 then return {title='Still loading',isHeader=false} end
  if state=='badid' and i==2 then return {questID=-9,title='Invalid',isHeader=false} end
  if state=='fractionalid' and i==2 then return {questID=100.5,isHeader=false} end
  if state=='header' and i==2 then return {title='Zone category',isHeader=true} end
  if state=='valid' then return {questID=200,title='Also active',isHeader=false} end
 end,
 GetQuestObjectives=function() return {} end,
 GetAllCompletedQuestIDs=function() return completedIDs end,
 IsQuestFlaggedCompleted=function()return false end,
}
local ns={}; assert(loadfile('QuestItemTracker/Core/History.lua'))('QuestItemTracker',ns)
ns.api.InitializeCharacterData()
local a=ns.api; local q=ns.state.DB.quests
local function check(expected,ctx)
 assert(q[100].status==expected[1],ctx..' record100 became '..q[100].status)
 assert(q[200].status==expected[2],ctx..' record200 became '..q[200].status)
end
for _,mode in ipairs({'missing','badcount','overflow','partial','noid','badid','fractionalid'}) do
 state=mode; a.SyncQuestHistory(true)
 check({'active','active'},mode..' snapshot must not reconcile')
end
-- Ordinary headers are allowed to have no quest ID.
state='header'
local headerMap, headerReliable=a.GetActiveQuestMap()
assert(headerReliable and headerMap[100], 'legitimate header marked incomplete')
-- A completed-ID import alone cannot declare a previously active quest
-- completed when the current quest log is unreadable.
completedIDs={200}
state='missing';a.SyncQuestHistory(true)
check({'active','active'},'completed IDs must not override unreadable active state')
completedIDs={}
state='valid';a.SyncQuestHistory(true)
check({'abandoned','active'},'valid quest log reconciles disappeared quest')
state='empty';a.SyncQuestHistory(true)
check({'abandoned','abandoned'},'valid empty quest log reconciles remaining quest')
print('PASS: unavailable/partial quest snapshots preserve active records; reliable snapshots reconcile')
