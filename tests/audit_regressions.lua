-- QIT mock Forever runtime: protect quest snapshot cache, native active quest
-- fallback, strict objective matching, and DB repeatable-status consistency.

local questLogCalls, completedListCalls, bagMetadataCalls = 0, 0, 0
local eventFrame, worker, activeObjectives
local history = {}
local currentItemId = 777
local allActive = {
    { questID = 1001, title = 'Iron Claw Quest', level = 32, frequency = 0 },
    { questID = 2002, title = 'Custom Bag Quest', level = 33, frequency = false },
}
local qnames = {[1001]='Iron Claw Quest',[2002]='Custom Bag Quest',[1003]='Other Quest'}
activeObjectives = {
    [1001] = {{type='item',text='Iron Claw Fragment: 1/4',numRequired=4,numFulfilled=1}},
    [2002] = {{type='monster',text='Kill 3 Mobs',numRequired=3,numFulfilled=0}},
}
local genericMethods = {}
setmetatable(genericMethods, {__index=function(t,name)
    local method = function() end; rawset(t,name,method); return method
end})
local function newFrame()
    local f={scripts={},events={}}
    function f:SetScript(k,fn) self.scripts[k]=fn end
    function f:RegisterEvent(name) self.events[name]=true end
    setmetatable(f,{__index=genericMethods})
    return f
end
function CreateFrame(_,name)
    local frame=newFrame()
    if not eventFrame then eventFrame=frame else worker=frame end
    return frame
end
function UnitName() return 'QA' end
function GetRealmName() return 'ForeverMock' end
function UnitFactionGroup() return 'Horde' end
function GetItemInfo() return 'Iron Claw' end
function GetBuildInfo() return 'test','test','test',16001 end
function date() return '2026-11-11' end
DEFAULT_CHAT_FRAME={AddMessage=function(_,msg) error('Unexpected message '..msg) end}
QuestItemTrackerDB={}
SlashCmdList={}
LibQuestieDB={RequireContract=function() return true end,
    Enum={factionRaceMasks={Alliance=2,Horde=1}}}
QuestDB={
  requiredSourceItems=function() return nil end,
  sourceItemId=function() return nil end,
  startedBy=function() return nil end,
  extraObjectives=function() return nil end,
    GetAllIds=function() return {1001,1003} end,
    objectives=function(id) if id==1001 then return {[3]={{777,'',132111}}} end;return {} end,
    name=function(id) return qnames[id] end,
    questLevel=function() return 32 end,
    requiredRaces=function() return 0 end,
    specialFlags=function(id) return id==1001 and 1 or 0 end,
}
ItemDB={
    relatedQuests=function(id) if id==777 then return {1001} end return nil end,
    startQuest=function() return 0 end,
    class=function() return 12 end,
    subClass=function() return 0 end,
}
C_QuestLog={
    GetNumQuestLogEntries=function() questLogCalls=questLogCalls+1;return #allActive end,
    GetInfo=function(i) return allActive[i] end,
    GetQuestObjectives=function(id) return activeObjectives[id] or {} end,
    GetTitleForQuestID=function(id) return qnames[id] end,
    GetAllCompletedQuestIDs=function() completedListCalls=completedListCalls+1;return history end,
    -- Omit IsQuestFlaggedCompleted to force the expensive fallback path.
    IsRepeatableQuest=function() return false end,
    IsQuestReplayable=function() return false end,
}
C_Container={
    GetContainerNumSlots=function(bag) return bag==0 and 1 or 0 end,
    GetContainerItemID=function(bag,slot) if bag==0 and slot==1 then return currentItemId end end,
    GetContainerItemInfo=function() return {stackCount=1} end,
    GetContainerItemQuestInfo=function(bag,slot)
        bagMetadataCalls=bagMetadataCalls+1
        if bag==0 and slot==1 then return {isQuestItem=true,questID=2002} end
    end,
}
NUM_BAG_SLOTS=4
local tooltip={lines={},callbacks={}}
function tooltip:GetItem() return 'Iron Claw','item:777' end
function tooltip:HookScript(k,fn) self.callbacks[k]=fn end
function tooltip:AddLine(line) table.insert(self.lines,line) end
function tooltip:Show() end
function tooltip:clear() self.lines={};if self.callbacks.OnTooltipCleared then self.callbacks.OnTooltipCleared(self) end end
GameTooltip=tooltip
ItemRefTooltip=nil
Minimap=nil
UIParent=nil

LibQuestieDB.Quest=QuestDB
LibQuestieDB.Item=ItemDB
dofile('tests/load_addon.lua')()
assert(eventFrame and eventFrame.scripts.OnEvent,'addon event handler missing')
local onEvent=eventFrame.scripts.OnEvent
onEvent(eventFrame,'PLAYER_LOGIN')
assert(QuestItemTrackerDB.activeCharacterKey=='ForeverMock::QA')
assert(eventFrame.events.BAG_UPDATE_DELAYED, 'bank cache should listen for deferred bag updates when the client supports them')
assert(completedListCalls==1, 'snapshot importer should run once on login')

-- While index is warming, use the quest log only once for a tooltip, not twice.
local beforeLog=questLogCalls
local beforeCompleted=completedListCalls
tooltip.callbacks.OnTooltipSetItem(tooltip)
assert(questLogCalls==beforeLog+1,'early tooltip read quest log more than once')
assert(completedListCalls==beforeCompleted,'full completed quest list must be cached')
local joined=table.concat(tooltip.lines,'\n')
assert(joined:find('Iron Claw Quest',1,true),'indexed/related active quest missing')
assert(joined:find('Custom Bag Quest',1,true),'second active quest missing from native metadata')
assert(joined:find('|cff33dd77NEEDED|r',1,true),
    'active quests must yield a single clear item-level recommendation')
assert(not joined:find('NEEDED NOW',1,true)
    and not joined:find('NEEDED · REPEATABLE',1,true),
    'per-quest text must not repeat the existing NEEDED recommendation')
local repeatHeading=assert(joined:find('REPEATABLE QUESTS',1,true),
    'repeatable group heading missing')
assert(joined:find('Custom Bag Quest',1,true)<repeatHeading,
    'false frequency must not place an ordinary active quest under repeatables')
assert(joined:find('Iron Claw Quest',1,true)>repeatHeading,
    'active repeatable must remain grouped under REPEATABLE QUESTS')
assert(not joined:find(' / Need ',1,true),
    'QuestieDB item icon ID incorrectly created a required quantity')
assert(not joined:find('Have 1 / Need 4',1,true),'different item substring falsely matched')
assert(not joined:find('Iron Claw Fragment: 1/4',1,true),'different objective detail incorrectly inherited')

-- Full index finish should not lose the second quest relation.
assert(worker and worker.scripts.OnUpdate,'quest index did not initialize')
worker.scripts.OnUpdate(worker)
tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
joined=table.concat(tooltip.lines,'\n')
assert(joined:find('Iron Claw Quest',1,true))
assert(joined:find('Custom Bag Quest',1,true))

-- Exact objective names still match and retain the correct detail/count.
activeObjectives[1001] = {{type='item',text='Iron Claw: 1/5',numRequired=5,numFulfilled=1}}
tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
joined=table.concat(tooltip.lines,'\n')
assert(joined:find('Have 1 / Need 5',1,true),'exact objective did not update required count')
-- The Forever client can reverse the same objective wording: "1/6 Item".
activeObjectives[1001] = {{type='item',text='1/6 Iron Claw',numRequired=6,numFulfilled=1}}
tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
joined=table.concat(tooltip.lines,'\n')
assert(joined:find('Have 1 / Need 6',1,true),
    'count-first objective wording did not match the exact item name')
activeObjectives[1001] = {{type='item',text='1/99 Iron Claw Fragment',numRequired=99,numFulfilled=1}}
tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
joined=table.concat(tooltip.lines,'\n')
assert(not joined:find('Need 99',1,true),
    'count-first objective matched a similarly named, different item')
activeObjectives[1001] = {{type='item',text='Iron Claw: 1/5',numRequired=5,numFulfilled=1}}
-- READY TO TURN IN conveys a distinct quest state and must remain visible.
allActive[1].isComplete=true
tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
joined=table.concat(tooltip.lines,'\n')
assert(joined:find('READY TO TURN IN',1,true),
    'compact status must retain ready-to-turn-in information')
allActive[1].isComplete=false

-- Corrupt live quest quantities must not slip into a misleading progress line.
for _,badRequired in ipairs({0,-5,1.5,math.huge}) do
    activeObjectives[1001] = {{type='item',text='Iron Claw: 1/5',
        numRequired=badRequired,numFulfilled=1}}
    tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
    local badCountText=table.concat(tooltip.lines,'\n')
    assert(not badCountText:find(' / Need ',1,true),
        'invalid objective quantity became a trusted requirement: '..tostring(badRequired))
end
activeObjectives[1001]={{type='item',text='Iron Claw: 1/5',numRequired=5,numFulfilled=1}}
-- Incomplete slot metadata must not silently turn this stack into one item.
local oldBagInfo=C_Container.GetContainerItemInfo
C_Container.GetContainerItemInfo=function()return nil end
tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
joined=table.concat(tooltip.lines,'\n')
assert(joined:find('Carrying unavailable',1,true),
    'missing stack metadata reported a made-up carrying count')
assert(joined:find('Have ? / Need 5',1,true),
    'missing carrying count must leave objective progress unknown')
C_Container.GetContainerItemInfo=oldBagInfo
tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
joined=table.concat(tooltip.lines,'\n')
assert(joined:find('Carrying 1',1,true)
    and joined:find('Have 1 / Need 5',1,true),
    'normal count did not recover when metadata became readable')
-- Changing quest history invalidates the cached fallback once, not per quest.
local oldCompletedCount=completedListCalls
onEvent(eventFrame,'QUEST_LOG_UPDATE')
tooltip:clear();tooltip.callbacks.OnTooltipSetItem(tooltip)
assert(completedListCalls == oldCompletedCount+1,
    'fallback completed ID lookup should run only once after invalidation')

-- Rapid-hovers: repeated rebuilds cannot duplicate QITF text or produce
-- inconsistent progress. Exercise live reads, not a cached static string.
for n=1,500 do
    tooltip:clear()
    local before=questLogCalls
    tooltip.callbacks.OnTooltipSetItem(tooltip)
    assert(questLogCalls==before+1, "rapid hover "..n..": extra quest-log scans")
    local lines=table.concat(tooltip.lines,'\n')
    local _,headers=lines:gsub("Quest Item Tracker Forever","")
    assert(headers==1, "rapid hover "..n..": missing or duplicate header")
    assert(lines:find('Carrying 1',1,true)
       and lines:find('Have 1 / Need 5',1,true),
       "rapid hover "..n..": inconsistent counts or progress")
end
print("PASS: 500 repeated tooltip rebuilds with stable decisions and no duplicate headers")
print('PASS: faction/UI branding + single quest scan + native multi-quest + exact objectives + DB repeatable + cached completed snapshot')
