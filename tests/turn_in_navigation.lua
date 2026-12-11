-- QITF v0.8 regression: optional navigation is conservative and read-only.
local function failWaypoint()error('QITF must not change any waypoint')end
local function vec(x,y)return {x=x,y=y,GetXY=function(self)return self.x*1000,self.y*1000 end}end
local instanceOverride
_G.CreateVector2D=vec
_G.C_Map={
 GetAreaInfo=function(area)
  return ({[1637]='Orgrimmar',[1519]='Stormwind City'})[area]
 end,
 GetBestMapForUnit=function(unit)assert(unit=='player');return 1454 end,
 GetPlayerMapPosition=function(id,unit)assert(id==1454 and unit=='player');return vec(.4,.4)end,
 GetWorldPosFromMapPos=function(id,p)
  if id==1453 then return 2,p end
  if id~=1454 then return nil end
  local inst=(instanceOverride and p.x<.3) and 2 or 1
  return inst,p
 end,
 SetUserWaypoint=failWaypoint,ClearUserWaypoint=failWaypoint,
}
local names={[201]='Quartermaster One',[202]='Quartermaster Two',
 [203]='Eastern Kingdoms Quartermaster',[299]='Unmapped NPC'}
local locations={[201]={[1637]={{20,20}}},[202]={[1637]={{50,50}}},
 [203]={[1519]={{40,40}}}}
_G.NpcDB={name=function(id)return names[id]end,
 zoneID=function()return 1637 end,
 spawns=function(id)return locations[id]end}
_G.ObjectDB={name=function()return nil end,spawns=function()return nil end}
local finishers={[1001]={{201}},[1002]={{202}},[1003]={{203}}}
_G.QuestDB={finishedBy=function(id)return finishers[id]end}
_G.LibQuestieDB={Support={Get=function(name)
 assert(name=='ZoneDB')
 return {private={areaIdToUiMapId='return {[1637]=1454,[1519]=1453}'}}
end}}
local ns={state={},api={
 SafeCall=function(fn,...)
  if type(fn)~='function' then return nil end
  local ok,a,b,c=pcall(fn,...)
  if ok then return a,b,c end
 end,
 SettingEnabled=function(key)return key=='showTurnInDetails'end,
}}
ns.LibQuestieDB=LibQuestieDB
ns.LibQuestieDB.Quest=QuestDB
ns.LibQuestieDB.Npc=NpcDB
ns.LibQuestieDB.Object=ObjectDB
assert(loadfile('QuestItemTracker/TurnIns/Locations.lua'))('QuestItemTracker',ns)
local nearest=ns.api.ClosestFactionTurnIn
local row={ids={1001,1002}}
_G.TomTom=nil
assert(nearest(row)==nil,'without TomTom there must be no closest hint')
local normal=ns.api.QuestTurnInDetails(1001,false)
assert(normal and normal[1]=='Quartermaster One — Orgrimmar',
 'NPC/zone display must not depend on TomTom')
_G.TomTom={AddWaypoint=failWaypoint,ClearWaypoint=failWaypoint,
 SetCrazyArrow=failWaypoint,ResetWaypointOptions=failWaypoint}
local originalTomTom=_G.TomTom
-- Both navigation addons may use shared read-only map APIs concurrently.
_G.RXPGuides={TomTom={AddWaypoint=failWaypoint,SetCrazyArrow=failWaypoint}}
local originalRXP=_G.RXPGuides.TomTom
assert(nearest(row)=='Quartermaster Two — Orgrimmar',
 'C_Map must rank comparable positions without legacy TomTom methods')
assert(nearest({ids={1001,1002,1003}})=='Quartermaster Two — Orgrimmar',
 'a valid turn-in on another continent must not hide the local closest')
assert(_G.TomTom==originalTomTom and _G.RXPGuides.TomTom==originalRXP,
 'QITF must not replace TomTom or RestedXP TomTom references')
local withCoords=ns.api.QuestTurnInDetails(1001,true)
assert(withCoords and withCoords[1]:find('(20.0, 20.0)',1,true),
 'opted-in coordinates should display as expected')
finishers[1001]={{201,299}}
assert(nearest(row)==nil,'an unlocated finisher must suppress closest')
finishers[1001]={{201}}
instanceOverride=true
assert(nearest(row)=='Quartermaster Two — Orgrimmar',
 'valid out-of-continent candidates must be ignored, not veto local results')
local originalSecond=locations[202]
locations[202]={[1637]={{10,10}}}
assert(nearest(row)==nil,'all finishers on other continents means no local hint')
locations[202]=originalSecond
instanceOverride=nil
locations[201]={[9999]={{20,20}}}
assert(nearest(row)==nil,'unmapped locations cannot produce a ranking')
locations[201]={[1637]={{20,20}}}
locations[202]={[1637]={{0/0,50}}}
assert(nearest(row)==nil,'NaN coordinates must not produce a ranking')
locations[202]={[1637]={{50,50}}}
_G.LibStub=function(name,optional)
 if name~='HereBeDragons-2.0' then return nil end
 return {GetPlayerWorldPosition=function()return 400,400,1 end,
  GetWorldCoordinatesFromZone=function(_,x,y,map)
   if map==1454 then return x*1000,y*1000,1 end
   if map==1453 then return x*1000,y*1000,2 end
  end}
end
assert(nearest(row)=='Quartermaster Two — Orgrimmar',
 'HBD must use QuestieDB finisher world positions')
assert(nearest({ids={1001,1002,1003}})=='Quartermaster Two — Orgrimmar',
 'HBD and RestedXP coexist with cross-continent finishers')
_G.TomTom=nil
assert(nearest(row)==nil,'TomTom is opt-in even when HBD is present')
print('READ-ONLY TURN-IN NAVIGATION TESTS PASSED')
