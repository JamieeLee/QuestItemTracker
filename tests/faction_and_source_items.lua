-- Mock Forever regression: faction filtering + quest-provided item recognition.
_G.QuestItemTrackerDB={settings={filterByFaction=false}}
_G.DEFAULT_CHAT_FRAME={AddMessage=function() end}
_G.SlashCmdList={}
_G.NUM_BAG_SLOTS=4
_G.NUM_BANKBAGSLOTS=7
_G.BANK_CONTAINER=-1
_G.UnitName=function() return 'Tester' end
_G.GetRealmName=function() return 'Forever' end
_G.GetBuildInfo=function() return '1.60','x','x',16001 end
_G.GetQuestDifficultyColor=function() return {r=1,g=0.5,b=0} end
local faction='Horde'
local raceID=2
local classFile,classID='WARRIOR',1
_G.UnitFactionGroup=function() return faction end
_G.UnitRace=function() return 'Race','Race',raceID end
_G.UnitClass=function() return 'Class',classFile,classID end
local ally=4294967373
local horde=8589934770
_G.LibQuestieDB={RequireContract=function(v) return v==4 end,Enum={factionRaceMasks={Alliance=ally,Horde=horde},raceMaskById={[1]=1,[2]=2,[6]=32,[95]=4294967296,[96]=8589934592},classKeys={WARRIOR=1,MAGE=128}}}
local names={ [100]='Horde Finished',[200]='Alliance Future',[300]='Neutral Work',[6134]='Ghost-o-plasm Round Up',[400]='Alliance Skyborne',[500]='Horde Skyborne',[601]='Spell tool',[602]='Required source',[603]='Item starter',[604]='Event reference',[605]='Reward-only',[606]='Repeatable item',[700]='Mage-only quest',[701]='Warrior-only quest'}
local levels={ [100]=18,[200]=19,[300]=20,[6134]=39,[400]=60,[500]=60,[601]=30,[602]=30,[603]=30,[604]=30,[605]=30,[606]=30,[700]=25,[701]=25}
local raceMasks={ [100]=horde,[200]=ally,[300]=0,[6134]=0,[400]=4294967296,[500]=8589934592}
_G.QuestDB={
 GetAllIds=function()return {100,200,300,400,500,601,602,603,604,605,606,6134,700,701} end,
 name=function(id)return names[id] end,
 questLevel=function(id)return levels[id] end,
 requiredRaces=function(id)return raceMasks[id] end,
 requiredClasses=function(id)return id==700 and 128 or id==701 and 1 or 0 end,
 objectives=function(id)
  if id==100 or id==200 then return {nil,nil,{{9001,'Mixed item',3}}} end
   if id==700 or id==701 then return {nil,nil,{{9300,'Class quest item',1}}} end
  if id==300 then return {nil,nil,{{9003,'Neutral item',2}}} end
  if id==400 or id==500 then return {nil,nil,{{9004,'Skyborne item',2}}} end
  if id==601 then return {[6]={{8,'Cast spell',9101}}} end
  if id==606 then return {[3]={{9107,'Repeat item',2}}} end
  return {nil,nil,{{15849,'Ghost-o-Plasm',8}}}
 end,
 requiredSourceItems=function(id)return id==602 and {9102} or nil end,
 startedBy=function(id)return id==603 and {[3]={9103}} or nil end,
 extraObjectives=function(id)return id==604 and {{{},3,'Event',0,{{'item',9105}}}} or nil end,
 specialFlags=function(id)return id==606 and 1 or 0 end,
 sourceItemId=function(id)return id==6134 and 15848 or 0 end,
}
_G.ItemDB={relatedQuests=function(id)
 if id==9001 then return {100,200} end
  if id==9300 then return {700,701} end
 if id==9003 then return {300} end
 if id==9004 then return {400,500} end
 if id==9101 then return {601} end
 if id==9103 then return {603} end
 if id==9105 then return {604} end
 if id==9107 then return {606} end
 -- Item 15848 has no reverse relation: the active-quest fallback must work.
 return nil
 end, startQuest=function(id)return id==9104 and 603 or 0 end, questRewards=function(id)return id==9106 and {605} end}
LibQuestieDB.Quest=QuestDB
LibQuestieDB.Item=ItemDB
-- The named contract-6 view may expose the optional contract-7 listener.
local correctionsChanged, subscriptionCount
subscriptionCount=0
_G.GetLibQuestieDB=function(contract,addon)
 assert(contract==6 and addon=='QuestItemTracker')
 return LibQuestieDB
end
LibQuestieDB.RegisterCorrectionsChangedCallback=function(addon,callback)
 assert(addon=='QuestItemTracker' and type(callback)=='function')
 subscriptionCount=subscriptionCount+1
 correctionsChanged=callback
end
_G.C_Item={GetItemName=function(id)return ({[9001]='Mixed Item',[9003]='Neutral Item',[9004]='Skyborne Item',[15848]='Crate of Ghost Magnets',[6948]='Hearthstone',[9101]='Spell tool',[9102]='Required source',[9103]='Quest starter',[9104]='Item starter via itemDB',[9105]='Event item',[9106]='Reward-only',[9107]='Repeat item',[9300]='Class quest item'})[id] end}
_G.GetItemInfo=function(id)return C_Item.GetItemName(id) end
local completed={[100]=true,[606]=true,[701]=true}
_G.C_QuestLog={
 GetNumQuestLogEntries=function()return 2 end,
 GetInfo=function(i) if i==1 then return {questID=6134,isHeader=false,title=names[6134],level=39,isComplete=false} end if i==2 then return {questID=602,isHeader=false,title=names[602],level=30,isComplete=false} end end,
 GetQuestObjectives=function()return {} end,
 GetAllCompletedQuestIDs=function()return {100,606,701} end,
 IsQuestFlaggedCompleted=function(id)return completed[id] or false end,
 IsRepeatableQuest=function()return false end,
 IsQuestReplayable=function()return false end,
 IsQuestTrivial=function()return false end,
 GetQuestDifficultyLevel=function(id)return levels[id] end,
 GetTitleForQuestID=function(id)return names[id] end,
}
_G.BankFrame={IsShown=function()return false end}
local itemcounts={[9001]=1,[9003]=2,[9004]=1,[15848]=1}
local inventory={{id=9001,count=1},{id=9003,count=2},{id=9004,count=1},{id=15848,count=1}}
_G.C_Container={
 GetContainerNumSlots=function(b)return b==0 and #inventory or 0 end,
 GetContainerItemID=function(b,slot)return b==0 and inventory[slot] and inventory[slot].id end,
 GetContainerItemInfo=function(b,slot)return b==0 and inventory[slot] and {stackCount=inventory[slot].count} end,
}
local frames={}
local function Frame(kind,name,parent)
 local f={kind=kind,name=name,parent=parent,scripts={},events={},shown=true}
 function f:RegisterEvent(x) self.events[x]=true end
 function f:SetScript(k,v)self.scripts[k]=v end
 function f:Show()self.shown=true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
 function f:Hide()self.shown=false end
 function f:IsShown()return self.shown end
 function f:SetChecked(x)self.checked=x end
 function f:GetChecked()return self.checked end
 function f:SetText(x)self.text=x end
 function f:SetSize()end
 function f:SetPoint()end
 function f:ClearAllPoints()end
 function f:GetCenter()return 570,460 end
 function f:StartMoving()end
 function f:StopMovingOrSizing()end
 function f:SetFrameStrata()end
 function f:EnableMouse()end
 function f:SetMovable()end
 function f:SetClampedToScreen()end
 function f:RegisterForDrag()end
 function f:RegisterForClicks()end
 function f:SetHeight()end
 function f:SetWidth()end
 function f:SetAllPoints()end
 function f:SetTexture()end
 function f:SetColorTexture()end
 function f:SetTexCoord()end
 function f:CreateTexture()return Frame('Texture',nil,self) end
 function f:CreateFontString()return Frame('FontString',nil,self) end
 frames[#frames+1]=f
 return f
end
_G.CreateFrame=Frame
_G.UIParent=Frame('Frame','UIParent')
_G.Minimap=Frame('Frame','Minimap')
function Minimap:GetCenter()return 500,500 end
local typed
_G.Enum={TooltipDataType={Item=222}}
_G.TooltipDataProcessor={AddTooltipPostCall=function(_,cb)typed=cb end}
_G.GameTooltip={lines={},scripts={}}
function GameTooltip:HookScript(event,cb)self.scripts[event]=cb end
function GameTooltip:AddLine(line)self.lines[#self.lines+1]=line end
function GameTooltip:GetItem()return nil,nil end
function GameTooltip:Show()self.shown=true end
function GameTooltip:Hide()self.shown=false end
function GameTooltip:SetBagItem()end
function GameTooltip:SetHyperlink()end
function GameTooltip:SetOwner()end
function GameTooltip:ClearLines()self.lines={} end
_G.hooksecurefunc=function(obj,key,hook)
 local func=obj[key]; obj[key]=function(self,...)local ret=func(self,...); hook(self,...);return ret end
end
local ns=dofile('tests/load_addon.lua')()
local main,button,panel
for _,f in ipairs(frames) do if f.events.PLAYER_LOGIN then main=f end end
assert(main,'main frame not found')
main.scripts.OnEvent(main,'PLAYER_LOGIN')
assert(typed,'typed hook missing')
local function tooltip(id)
 GameTooltip:ClearLines()
 if GameTooltip.scripts.OnTooltipCleared then GameTooltip.scripts.OnTooltipCleared(GameTooltip) end
 typed(GameTooltip,{id=id,type=222})
 return table.concat(GameTooltip.lines,'\n')
end
-- Source-given crate is recognized immediately, with ItemDB.relatedQuests() nil,
-- before QuestieDB's background index has had an OnUpdate tick.
local early=tooltip(15848)
assert(early:find('Ghost-o-plasm Round Up',1,true), 'crate not recognized during index warmup: '..early)
assert(early:find('NEEDED',1,true), 'crate incorrectly marked no longer needed while active')
assert(not early:find('SAFE TO DELETE',1,true),'warmup must not say safe to delete')
for _,f in ipairs(frames) do
 if f~=main and f.scripts.OnUpdate then
  for i=1,20 do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,0.016) end end
 end
end
local final=tooltip(15848)
assert(final:find('Ghost-o-plasm Round Up',1,true),'index did not register quest-giver-provided sourceItemId')
assert(final:find('NEEDED',1,true),'provided active item not marked NEEDED')
assert(tooltip(6948)=='','ordinary item was decorated')
local filtered=tooltip(9001)
assert(filtered:find('Horde Finished',1,true),'Horde quest absent: '..filtered)
assert(not filtered:find('Alliance Future',1,true),'Alliance quest leaked into Horde tooltip')
assert(filtered:find('SAFE TO DELETE',1,true),'opposing unfinished quest incorrectly forced KEEP: '..filtered)
-- A broken live quest-log API must not turn older completed quests into
-- an unqualified delete recommendation even after the DB index is ready.
local originalQuestCount = C_QuestLog.GetNumQuestLogEntries
C_QuestLog.GetNumQuestLogEntries=function() return nil end
local unreliable=tooltip(9001)
assert(not unreliable:find('SAFE TO DELETE',1,true),
  'unreadable quest log must suppress SAFE TO DELETE: '..unreliable)
assert(unreliable:find('Quest log unavailable',1,true),
  'unavailable quest log should explain limited guidance')
C_QuestLog.GetNumQuestLogEntries=originalQuestCount
-- A table-shaped but incomplete non-header row is just as unreliable as
-- a fully unavailable quest log for SAFE TO DELETE advice.
local originalQuestInfo=C_QuestLog.GetInfo
C_QuestLog.GetInfo=function(i)
 if i==2 then return {title='Partially loaded',isHeader=false} end
 return originalQuestInfo(i)
end
local malformed=tooltip(9001)
assert(not malformed:find('SAFE TO DELETE',1,true)
    and malformed:find('Quest log unavailable',1,true),
  'malformed quest entry must suppress deletion advice: '..malformed)
C_QuestLog.GetInfo=originalQuestInfo
assert(tooltip(9003):find('Neutral Work',1,true),'unrestricted quest must show on both factions')
local sky=tooltip(9004)
assert(sky=='','Orc should not see same-faction Skyborne-only quests: '..sky)
raceID=96
sky=tooltip(9004)
assert(sky:find('Horde Skyborne',1,true) and not sky:find('Alliance Skyborne',1,true),'Horde Skyborne high-bit race mask intersects incorrectly')
raceID=2
for _,f in ipairs(frames) do if f.name=='QITMinimapButton' then button=f end end
assert(button and button.scripts.OnClick,'minimap missing')
button.scripts.OnClick(button,'LeftButton')
for _,f in ipairs(frames) do if f.name=='QITOptionsPanel' then panel=f end end
assert(panel and panel:IsShown(),'settings panel missing')
local checks={}
for _,f in ipairs(frames) do if f.kind=='CheckButton' then checks[#checks+1]=f end end
assert(#checks==4,'faction filtering is automatic: expected 4 switches plus inventory mode, got '..#checks)
assert(QuestItemTrackerDB.settings.filterByFaction==nil,'old faction checkbox preference must be cleared during migration')
-- A player upgrading from an older version might have disabled the old toggle.
-- The legacy SavedVariables preference must not restore opposing-faction quests.
QuestItemTrackerDB.settings.filterByFaction=false
local legacyOff=tooltip(9001)
assert(legacyOff:find('Horde Finished',1,true) and
    not legacyOff:find('Alliance Future',1,true),
    'legacy disabled faction option bypassed the permanent filter')
assert(legacyOff:find('SAFE TO DELETE',1,true),
    'opposing faction must not influence the retention recommendation')
QuestItemTrackerDB.settings.filterByFaction=nil
faction='Alliance'
raceID=1
local alliance=tooltip(9001)
assert(alliance:find('Alliance Future',1,true) and not alliance:find('Horde Finished',1,true),'Alliance view did not filter Horde quest')
assert(alliance:find('KEEP',1,true),'Alliance future item should be kept')
local allianceSky=tooltip(9004)
assert(allianceSky=='','Human should not see Alliance Skyborne-only quest: '..allianceSky)
raceID=95
allianceSky=tooltip(9004)
assert(allianceSky:find('Alliance Skyborne',1,true) and not allianceSky:find('Horde Skyborne',1,true),'Alliance Skyborne high-bit race mask incorrect')
raceID=1
local classQuests=tooltip(9300)
assert(classQuests:find('Warrior-only quest',1,true) and not classQuests:find('Mage-only quest',1,true),
  'Warrior should not see Mage-only quest: '..classQuests)
assert(classQuests:find('SAFE TO DELETE',1,true),
  'unfinished Mage-only quest falsely forced Warrior to KEEP: '..classQuests)
classFile,classID='MAGE',8
classQuests=tooltip(9300)
assert(classQuests:find('Mage-only quest',1,true) and not classQuests:find('Warrior-only quest',1,true),
  'Mage should not see Warrior-only quest: '..classQuests)
assert(classQuests:find('KEEP',1,true) and not classQuests:find('SAFE TO DELETE',1,true),
  'uncompleted Mage quest must keep the item: '..classQuests)
assert(ns.api.QuestMatchesPlayerEligibility(701,{[701]={questID=701}}),
  'accepted class-restricted quests must remain visible')
assert(ns.api.QuestMatchesPlayerEligibility(500,{[500]={questID=500}}),
  'accepted opposing-faction quests must remain visible')
classFile,classID='WARRIOR',1
-- Item-bearing quest paths that previously fell through QIT's lookup.
assert(tooltip(9101):find('Spell tool',1,true),'spell-use item not indexed')
local neededSource=tooltip(9102)
assert(neededSource:find('Required source',1,true) and neededSource:find('NEEDED',1,true),'requiredSourceItems wrongly treated as a starter')
assert(tooltip(9103):find('STARTS QUEST',1,true),'quest-side item starter missing')
assert(tooltip(9104):find('KEEP',1,true),'ItemDB.startQuest missing')
local event=tooltip(9105)
assert(event:find('Event reference',1,true) and event:find('REVIEW',1,true) and not event:find('SAFE TO DELETE',1,true),'event reference incorrectly declared safe')
assert(tooltip(9106)=='','reward-only item should not be decorated')
local repeatable=tooltip(9107)
assert(repeatable:find('KEEP',1,true) and not repeatable:find('SAFE TO DELETE',1,true),'QuestieDB repeatable flag was ignored')
-- A different active quest with a blank item objective must not clutter a
-- positively identified quest-item tooltip. However, uncertainty still
-- blocks deletion recommendations and remains visible for ambiguous items.
local originalSharedObjectives=C_QuestLog.GetQuestObjectives
C_QuestLog.GetQuestObjectives=function(id)
 if id==6134 then return {{type='item',text=' '}} end
 return originalSharedObjectives(id)
end
local confirmedNeeded=tooltip(9102)
assert(confirmedNeeded:find('NEEDED',1,true)
    and not confirmedNeeded:find('Active item objectives incomplete',1,true),
    'unrelated blank objective incorrectly warned on verified NEEDED item')
local confirmedKeep=tooltip(9107)
assert(confirmedKeep:find('KEEP',1,true)
    and not confirmedKeep:find('Active item objectives incomplete',1,true),
    'unrelated blank objective incorrectly warned on verified KEEP item')
local ambiguous=tooltip(9105)
assert(ambiguous:find('REVIEW',1,true)
    and ambiguous:find('Active item objectives incomplete',1,true),
    'unverified item must retain incomplete objective warning')
local unsafeDelete=tooltip(9300)
assert(not unsafeDelete:find('SAFE TO DELETE',1,true)
    and unsafeDelete:find('Active item objectives incomplete',1,true),
    'missing objective text must continue blocking SAFE TO DELETE')
C_QuestLog.GetQuestObjectives=originalSharedObjectives
assert(tooltip(9300):find('SAFE TO DELETE',1,true),
    'safe deletion verdict should recover once objective evidence is restored')
-- Fault injection against the real tooltip renderer and indexing worker.
-- A completed Warrior quest provides the baseline for the deletion gate.
local function drainIndex()
 local passes=0
 while ns.state.dbIndexRunning do
  passes=passes+1
  assert(passes<20,'index worker did not terminate')
  for _,f in ipairs(frames) do
   if f~=main and f.scripts.OnUpdate then f.scripts.OnUpdate(f,0.016) end
  end
 end
end
local function noDelete(context)
 local lines=tooltip(9300)
 assert(not lines:find('SAFE TO DELETE',1,true),context..' must suppress deletion advice')
 return lines
end
assert(tooltip(9300):find('SAFE TO DELETE',1,true),'healthy baseline missing')
-- A live correction may add a future item use not present in the old reverse
-- link. Immediately block deletion, then rebuild from the corrected quest data.
assert(subscriptionCount==1 and correctionsChanged,'correction listener not registered once')
local correctionObjectives=QuestDB.objectives
local correctionIds=QuestDB.GetAllIds
local idReads=0
QuestDB.GetAllIds=function()
 idReads=idReads+1
 return correctionIds()
end
QuestDB.objectives=function(id)
 if id==300 then return {[3]={{9003,'Neutral item',2},{9300,'Class quest item',1}}} end
 return correctionObjectives(id)
end
local pinnedHidden=false
assert(ns.state.qitCaptures[GameTooltip],'expected tooltip capture')
ns.state.pinnedInfo={itemID=9300,frame={Hide=function() pinnedHidden=true end}}
correctionsChanged({Npc=true,Object=true})
assert(pinnedHidden and not ns.state.pinnedInfo and not ns.state.qitCaptures[GameTooltip],
 'database corrections must discard stale pin snapshots')
assert(ns.state.dbIndexReady and idReads==0,'location correction must not rebuild item index')
correctionsChanged({Quest=true})
correctionsChanged({Item=true})
assert(not ns.state.dbIndexReady and ns.state.dbIndexRunning,'old index stayed authoritative')
assert(next(ns.state.itemQuestIndex)==nil,'stale reverse relations survived invalidation')
assert(idReads==0,'correction delivery performed an immediate index scan')
noDelete('queued correction rebuild')
drainIndex()
assert(idReads==1 and subscriptionCount==1,'correction batch must rebuild exactly once')
assert(tooltip(9300):find('KEEP',1,true),'new future quest use did not prevent deletion')
-- Withdrawal removes stale associations too.
QuestDB.objectives=correctionObjectives
correctionsChanged({Quest=true})
drainIndex()
assert(tooltip(9300):find('SAFE TO DELETE',1,true),'withdrawn relation stayed in the index')
QuestDB.GetAllIds=correctionIds

local originalObjectives=C_QuestLog.GetQuestObjectives
local badObjectives={
 function() error('simulated objective failure') end,
 function() return nil end,
 function() return false end,
 function() return {false} end,
 function() return {[2]={type='item',text='Other item'}} end,
}
for _,bad in ipairs(badObjectives) do
 C_QuestLog.GetQuestObjectives=bad
 local lines=noDelete('objective read failure')
 assert(lines:find('Quest log unavailable',1,true),'objective failure status missing')
 assert(tooltip(9102):find('NEEDED',1,true),'verified active use lost during objective failure')
end
C_QuestLog.GetQuestObjectives=nil
noDelete('missing objective accessor')
C_QuestLog.GetQuestObjectives=originalObjectives
assert(tooltip(9300):find('SAFE TO DELETE',1,true),'valid empty objectives did not recover')
local fields={'objectives','requiredSourceItems','sourceItemId','startedBy','extraObjectives'}
local function rebuildIndex()
 ns.state.dbIndexReady=false
 ns.api.BuildQuestItemIndex()
 drainIndex()
end
for _,field in ipairs(fields) do
 local original=QuestDB[field]
 QuestDB[field]=function(id)
  if id==700 then error('simulated relation lookup failure') end
  return original(id)
 end
 rebuildIndex()
 assert(not ns.state.dbIndexReady and ns.state.dbIndexFailed,'failed index lookup must not establish readiness')
 local lines=noDelete('failed index lookup')
 assert(lines:find('Quest data incomplete',1,true),'incomplete index status missing')
 assert(tooltip(9102):find('NEEDED',1,true),'verified use lost during incomplete indexing')
 QuestDB[field]=original
 ns.api.BuildQuestItemIndex()
 drainIndex()
 assert(ns.state.dbIndexReady and not ns.state.dbIndexFailed,'index did not recover after provider restoration')
 assert(tooltip(9300):find('SAFE TO DELETE',1,true),'valid index did not restore deletion guidance')
end
local originalAccessor=QuestDB.startedBy
QuestDB.startedBy=nil
rebuildIndex()
assert(not ns.state.dbIndexReady and ns.state.dbIndexFailed,'missing relation accessor must not establish readiness')
noDelete('missing index accessor')
QuestDB.startedBy=originalAccessor
ns.api.BuildQuestItemIndex()
drainIndex()
assert(ns.state.dbIndexReady and not ns.state.dbIndexFailed,'missing accessor recovery failed')
local originalIds=QuestDB.GetAllIds
for _,bad in ipairs({function() return {} end,function() return {[1]=701,[3]=700} end,
    function() return {701,false} end,function() error('simulated ID failure') end}) do
 QuestDB.GetAllIds=bad
 rebuildIndex()
 assert(not ns.state.dbIndexReady and ns.state.dbIndexFailed,'invalid quest ID list must not establish readiness')
 noDelete('invalid quest ID list')
end
QuestDB.GetAllIds=originalIds
ns.api.BuildQuestItemIndex()
drainIndex()
assert(ns.state.dbIndexReady and not ns.state.dbIndexFailed,'ID-list recovery failed')
assert(tooltip(9300):find('SAFE TO DELETE',1,true),'healthy guidance did not recover')
print('PASS: objective and index fault injection, conservative advice, and recovery')
-- Active item objectives may be the only evidence of a custom quest use.
local originalName, originalInfo = C_Item.GetItemName, GetItemInfo
local liveText = "Class quest item: 0/1"
local liveType = "item"
C_QuestLog.GetQuestObjectives = function(id)
 if id == 6134 then return {{type=liveType,text=liveText,numFulfilled=0,numRequired=1}} end
 return {}
end
assert(tooltip(9300):find('NEEDED',1,true),'resolved fallback did not identify active item use')
C_Item.GetItemName = function(id) if id ~= 9300 then return originalName(id) end end
GetItemInfo = function(id) if id ~= 9300 then return originalInfo(id) end end
local missingName = noDelete('unresolved item name')
assert(missingName:find('Active item objectives incomplete',1,true),'missing name warning absent')
assert(not missingName:find('No remaining known quest uses',1,true),'uncertain name falsely ruled out active use')
assert(tooltip(9102):find('NEEDED',1,true),'unrelated verified use lost')
-- The synthetic display label must not be treated as an objective name.
liveText = 'Item 9300: 0/1'
assert(not noDelete('placeholder item name'):find('NEEDED',1,true),'placeholder matched a live objective')
-- Uncached names alone do not disable deletion when only non-item objectives exist.
liveType = 'monster'
assert(tooltip(9300):find('SAFE TO DELETE',1,true),'non-item objective unnecessarily blocked deletion')
C_Item.GetItemName, GetItemInfo = originalName, originalInfo
liveType = 'item'
for _,badText in ipairs({false, '', '   ', 123}) do
 liveText = badText
 local lines = noDelete('unreadable item objective text')
 assert(lines:find('Active item objectives incomplete',1,true),'unreadable objective warning absent')
 assert(not lines:find('No remaining known quest uses',1,true),'unreadable text falsely ruled out active use')
end
liveText = nil
noDelete('missing item objective text')
liveText = "Class quest item: 0/1"
assert(tooltip(9300):find('NEEDED',1,true),'resolved objective did not recover active use')
liveText = "Unrelated item: 0/1"
assert(tooltip(9300):find('SAFE TO DELETE',1,true),'readable unrelated objective did not restore guidance')
C_QuestLog.GetQuestObjectives = originalObjectives
assert(tooltip(9300):find('SAFE TO DELETE',1,true),'empty objectives did not restore guidance')
print('PASS: active objective name reliability, conservative advice, and recovery')
print('CHARACTER ELIGIBILITY + PROVIDED-ITEM TESTS PASSED')