-- Independent oracle for race/class eligibility. No production bit helper is reused.
local ns={state={DB={settings={}}},api={
  SafeCall=function(fn,...)
    if type(fn)~="function" then return nil end
    local ok,a,b,c,d=pcall(fn,...)
    if ok then return a,b,c,d end
    return nil
  end,
  GetItemIDFromLink=function() return nil end,
}}
local races={
  {"Human","Alliance",1,1},
  {"Orc","Horde",2,2},
  {"Dwarf","Alliance",3,4},
  {"NightElf","Alliance",4,8},
  {"Undead","Horde",5,16},
  {"Tauren","Horde",6,32},
  {"Gnome","Alliance",7,64},
  {"Troll","Horde",8,128},
  {"SkyborneA","Alliance",95,4294967296},
  {"SkyborneH","Horde",96,8589934592},
}
local classes={
  {"WARRIOR",1,1},{"PALADIN",2,2},{"HUNTER",3,4},
  {"ROGUE",4,8},{"PRIEST",5,16},{"DEATHKNIGHT",6,32},
  {"SHAMAN",7,64},{"MAGE",8,128},{"WARLOCK",9,256},
  {"MONK",10,512},{"DRUID",11,1024},
}
local ally,horde=4294967373,8589934770
local byRace,byClass={},{}
for _,p in ipairs(races) do byRace[p[3]]=p[4] end
for _,p in ipairs(classes) do
  byClass[p[1]=="DEATHKNIGHT" and "DEATH_KNIGHT" or p[1]]=p[3]
end
_G.LibQuestieDB={Enum={
  raceMaskById=byRace,
  factionRaceMasks={Alliance=ally,Horde=horde},
  classKeys=byClass,
}}
local playerRace,playerClass
_G.UnitFactionGroup=function()return playerRace[2] end
_G.UnitRace=function()return playerRace[1],playerRace[1],playerRace[3] end
_G.UnitClass=function()return playerClass[1],playerClass[1],playerClass[2] end
local requiredRace,requiredClass
_G.QuestDB={
  requiredRaces=function()return requiredRace end,
  requiredClasses=function()return requiredClass end,
}
ns.LibQuestieDB=LibQuestieDB
ns.LibQuestieDB.Quest=QuestDB
assert(loadfile("QuestItemTracker/Core/Settings.lua"))("QuestItemTracker",ns)
local visible=assert(ns.api.QuestMatchesPlayerEligibility)
-- Independent arithmetic oracle for exactly one player race/class bit.
local function contains(mask,bit)
  return type(mask)~="number" or mask<=0
    or math.floor(mask/bit)%2==1
end
local racesToTry={0,-1,1,2,4,8,16,32,64,128,4294967296,
  8589934592,ally,horde,1+2,1+4+4294967296,2+32+8589934592,
  4294967296+8589934592,"unknown"}
local classesToTry={0,-1,1,2,4,8,16,32,64,128,256,512,
  1024,1+128,1+2+128,2047,"unknown"}
local checked=0
for _,r in ipairs(races) do
  playerRace=r
  for _,c in ipairs(classes) do
    playerClass=c
    for _,rm in ipairs(racesToTry) do
      requiredRace=rm
      for _,cm in ipairs(classesToTry) do
        requiredClass=cm
        local expected=contains(rm,r[4]) and contains(cm,c[3])
        local actual=visible(7001,{})
        assert(actual==expected,
          ("eligibility oracle mismatch: %s %s race=%s class=%s expected=%s actual=%s")
            :format(r[1],c[1],tostring(rm),tostring(cm),
              tostring(expected),tostring(actual)))
        checked=checked+1
      end
    end
  end
end
assert(checked>=30000,"insufficient oracle combinations: "..checked)

playerRace,playerClass=races[1],classes[1]
requiredRace,requiredClass=8589934592,128
assert(not visible(7001,{}),"opposing race/class was not filtered")
assert(visible(7001,{[7001]={questID=7001}}),
  "accepted quest hidden despite current quest log")

requiredRace,requiredClass=nil,nil
assert(visible(7001,{}),"missing restrictions did not fail open")
QuestDB.requiredRaces=function()error("unavailable race metadata")end
QuestDB.requiredClasses=function()error("unavailable class metadata")end
assert(visible(7001,{}),"unavailable restrictions did not fail open")
QuestDB.requiredRaces=function()return requiredRace end
QuestDB.requiredClasses=function()return requiredClass end

requiredRace,requiredClass=8589934592,0
local previousRace=UnitRace
_G.UnitRace=function()return nil,nil,nil end
assert(not visible(7001,{}),"opposing faction leaked with missing UnitRace")
_G.UnitRace=previousRace
requiredRace,requiredClass=0,128
local previousClass=UnitClass
_G.UnitClass=function()return nil,nil,nil end
assert(visible(7001,{}),"unknown class fabricated exclusion")
_G.UnitClass=previousClass

-- Exact ID fallback: WoW's DEATHKNIGHT differs from QuestieDB DEATH_KNIGHT.
requiredRace=0
for _,c in ipairs(classes) do
  playerClass=c
  local key=c[1]=="DEATHKNIGHT" and "DEATH_KNIGHT" or c[1]
  local saved=LibQuestieDB.Enum.classKeys[key]
  LibQuestieDB.Enum.classKeys[key]=nil
  requiredClass=c[3]
  assert(visible(7001,{}),"numeric class-ID fallback failed: "..c[1])
  requiredClass=(c[3]==1) and 128 or 1
  assert(not visible(7001,{}),"numeric class-ID fallback allowed wrong class: "..c[1])
  LibQuestieDB.Enum.classKeys[key]=saved
end

playerRace,playerClass=races[9],classes[1]
requiredClass,requiredRace=0,4294967296
assert(visible(7001,{}),"Alliance Skyborne high bit lost")
requiredRace=8589934592
assert(not visible(7001,{}),"Horde Skyborne bit leaked into Alliance")
playerRace=races[10]
assert(visible(7001,{}),"Horde Skyborne high bit lost")
requiredRace=4294967296
assert(not visible(7001,{}),"Alliance Skyborne bit leaked into Horde")

print(("CHARACTER ELIGIBILITY MATRIX PASS: %d independent combinations"):format(checked))
