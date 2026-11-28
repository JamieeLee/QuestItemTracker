-- Bank cache: stacked counts, scan throttling, partial scans and malformed data.
local root='QuestItemTracker/'
local function ok(v, label) assert(v, 'FAIL: '..label) end
local clock = 10
local changedCalls = 0
local shown = false
local bankCounts = {[1]={123,20},[2]={123,21},[3]={999,2}}
local function ns()
 return {state={DB={activeCharacterKey='Realm::Tester'},CHARACTER_DATA={}},api={SafeCall=function(fn,...)
  if type(fn)~='function' then return nil end
  local success,a,b,c,d=pcall(fn,...); if success then return a,b,c,d end
 end}}
end
GetTime=function() return clock end
BankFrame={IsShown=function() return shown end}
BANK_CONTAINER=-1
NUM_BAG_SLOTS=4
NUM_BANKBAGSLOTS=7
time=function() return 1795835000 end
date=function() return 'DATE' end
C_Container={}
C_Container.GetContainerNumSlots=function(bag)
 if bag==-1 then return 28 end
 return 0
end
C_Container.GetContainerItemID=function(bag,slot)
 if bag==-1 then changedCalls=changedCalls+1; return bankCounts[slot] and bankCounts[slot][1] end
end
C_Container.GetContainerItemInfo=function(bag,slot)
 if bag==-1 and bankCounts[slot] then return {stackCount=bankCounts[slot][2]} end
end
local n=ns(); assert(loadfile(root..'Core/Inventory.lua'))('QuestItemTracker',n)
local a=n.api
shown=true
local carry,bank,live,cached=a.CountItemInventory(123)
ok(carry==0 and bank==41 and live and not cached,'two stacks add')
local first=changedCalls
for _=1,40 do a.CountItemInventory(123) end
ok(changedCalls==first,'no 40x tooltip bank rescans')
clock=clock+1.5
a.CountItemInventory(123)
ok(changedCalls==first,'no poll before 2 sec')
clock=clock+0.6
a.CountItemInventory(123)
ok(changedCalls>first,'poll after 2 sec')
bankCounts[1]={123,25}
a.MarkBankSnapshotDirty()
carry,bank,live=a.CountItemInventory(123)
ok(bank==46 and live,'bank event refreshes live totals')
local saved=n.state.CHARACTER_DATA.bankSnapshot
local originalBankIDs=C_Container.GetContainerItemID
local originalBankInfo=C_Container.GetContainerItemInfo
local originalBankSlots=C_Container.GetContainerNumSlots
shown=false
a.InvalidateBankLiveSnapshot()
carry,bank,live,cached=a.CountItemInventory(123)
ok(bank==46 and cached and not live,'close is cached')
shown=true
C_Container.GetContainerItemInfo=function(bag,slot)
 if bag==-1 then return nil end
end
a.MarkBankSnapshotDirty()
carry,bank,live,cached=a.CountItemInventory(123)
ok(bank==46 and cached and not live,'partial invalid scan cannot advertise live')
ok(n.state.CHARACTER_DATA.bankSnapshot==saved,'invalid scan preserves saved records')
-- A failed per-slot API read must not erase a previously verified bank cache.
C_Container.GetContainerItemInfo=originalBankInfo
C_Container.GetContainerItemID=function(bag,slot)
 if bag==-1 and slot==2 then error('bank server data not ready') end
 return originalBankIDs(bag,slot)
end
a.MarkBankSnapshotDirty()
carry,bank,live,cached=a.CountItemInventory(123)
ok(bank==46 and cached and not live,'failed bank item-ID read must retain old cache')
ok(n.state.CHARACTER_DATA.bankSnapshot==saved,'failed slot read overwrote bank cache')
C_Container.GetContainerItemID=originalBankIDs
for _,invalid in ipairs({math.huge,1000000000,-1,1.5}) do
 C_Container.GetContainerNumSlots=function(bag)
  if bag==-1 then return invalid end
  return originalBankSlots(bag)
 end
 a.MarkBankSnapshotDirty()
 carry,bank,live,cached=a.CountItemInventory(123)
 ok(bank==46 and cached and not live,'invalid bank slot count trusted: '..tostring(invalid))
 ok(n.state.CHARACTER_DATA.bankSnapshot==saved,'invalid bank size overwrote verified cache')
end
C_Container.GetContainerNumSlots=function(bag)
 if bag==5 then return math.huge end
 return originalBankSlots(bag)
end
a.MarkBankSnapshotDirty()
carry,bank,live,cached=a.CountItemInventory(123)
ok(bank==46 and cached and not live,'invalid secondary bank-bag size trusted')
C_Container.GetContainerNumSlots=originalBankSlots
a.MarkBankSnapshotDirty()
carry,bank,live,cached=a.CountItemInventory(123)
ok(bank==46 and live and not cached,'bank scan did not recover from API failures')
shown=false
-- Malformed cache payload, version, and character mismatch must reject.
n.state.CHARACTER_DATA.bankSnapshot={format=1,payload='abc$',checksum='12345678'}
ok(not a.RestoreBankSnapshot(),'bad base64 rejected')
n.state.CHARACTER_DATA.bankSnapshot={format=9,payload=saved.payload,checksum=saved.checksum}
ok(not a.RestoreBankSnapshot(),'unknown format rejected')
n.state.CHARACTER_DATA.bankSnapshot=saved
n.state.DB.activeCharacterKey='Realm::SomeoneElse'
ok(not a.RestoreBankSnapshot(),'other character rejected')
-- Corrupt top-level/character SavedVariables containers cannot crash startup.
QuestItemTrackerDB={quests='bad', events=99, items=false, characters={['Realm::Tester']={quests=12,events=true,items='bad'}} , settings=42}
UnitName=function() return 'Tester' end
GetRealmName=function() return 'Realm' end
local h={}
assert(loadfile(root..'Core/History.lua'))('QuestItemTracker',h)
h.api.InitializeCharacterData()
ok(type(h.state.DB.characters)=='table','characters retained')
ok(type(h.state.DB.settings)=='table','settings restored')
ok(type(h.state.DB.events)=='table' and type(h.state.DB.items)=='table','history data restored')
print('PASS: bank aggregation, scan throttle, events, partial scans, malformed data')
