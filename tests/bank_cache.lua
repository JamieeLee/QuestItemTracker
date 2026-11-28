-- QITF bank-cache regression: live bank, deposits/withdrawals, relog,
-- tamper rejection, character isolation, and incomplete scans.
local dirname = 'QuestItemTracker/'
local function ok(value, label)
    if not value then error('FAILED: ' .. label, 2) end
end
local containers = {}
local shown = false
local now = 1795835000
local function makeNS()
    return { state={DB={characters={}, activeCharacterKey='Realm::Tester'}, CHARACTER_DATA={}},
        api={SafeCall=function(fn, ...) if type(fn) ~= 'function' then return nil end local success, a, b=pcall(fn, ...); if success then return a,b end end}}
end
local function loadInventory(ns)
    local code = assert(loadfile(dirname .. 'Core/Inventory.lua'))
    code('QuestItemTracker', ns)
    return ns.api
end
BankFrame = {IsShown=function() return shown end}
BANK_CONTAINER = -1
NUM_BAG_SLOTS = 4
NUM_BANKBAGSLOTS = 7
function time() return now end
function date(fmt, stamp) return 'STUBDATE ' .. tostring(stamp) end
C_Container = {
    GetContainerNumSlots=function(bag)
        if bag==-1 then return 28 end
        return containers[bag] and #containers[bag] or 0
    end,
    GetContainerItemID=function(bag, slot)
        return containers[bag] and containers[bag][slot] and containers[bag][slot][1] or nil
    end,
    GetContainerItemInfo=function(bag, slot)
        local row = containers[bag] and containers[bag][slot]
        return row and {stackCount=row[2]}
    end,
}
containers[-1] = {{12345,36}, {99887,5}}
containers[0] = {{12345,26}}
local ns = makeNS()
local api = loadInventory(ns)
local bag, bank, live, cached, stamped = api.CountItemInventory(12345)
ok(bag==26 and bank==0 and not live and not cached,'before first scan')
shown = true
bag,bank,live,cached = api.CountItemInventory(12345)
ok(bag==26 and bank==36 and live and not cached,'open bank live count')
local record = ns.state.CHARACTER_DATA.bankSnapshot
ok(record.format==1 and type(record.payload)=='string','record saved')
ok(not string.find(record.payload,'12345') and not string.find(record.payload,'36'),'counts are obfuscated')
ok(type(record.checksum)=='string' and #record.checksum==8, 'checksum stored')
shown=false
bag,bank,live,cached,stamped=api.CountItemInventory(12345)
ok(bag==26 and bank==36 and not live and cached and stamped==now,'closed bank cached count')
containers[0]={{12345,40}}
containers[-1]={{12345,22}, {99887,5}}
shown=true
api.ScanOpenBank()
shown=false
bag,bank,live,cached=api.CountItemInventory(12345)
ok(bag==40 and bank==22 and not live and cached, 'withdraw updates snapshot')
now = now + 100
containers[-1]={{12345,37}, {99887,5}}
containers[0]={{12345,25}}
shown=true
api.ScanOpenBank()
shown=false
bag,bank,live,cached=api.CountItemInventory(12345)
ok(bag==25 and bank==37 and cached,'deposit updates snapshot')
-- Reload: reuse only SavedVariables, never in-memory bankCache.
local nextNS = makeNS()
nextNS.state.DB = ns.state.DB
nextNS.state.DB.characters[nextNS.state.DB.activeCharacterKey] = ns.state.CHARACTER_DATA
nextNS.state.CHARACTER_DATA = nextNS.state.DB.characters[nextNS.state.DB.activeCharacterKey]
local nextAPI = loadInventory(nextNS)
ok(nextAPI.RestoreBankSnapshot(),'reload restores snapshot')
bag,bank,live,cached,stamped=nextAPI.CountItemInventory(12345)
ok(bag==25 and bank==37 and cached and stamped==now,'reload values retained')
ok(nextAPI.CountItemInventory(99887) == 0,'other item carried remains zero')
-- Detect damaged data, without ever using it in the display.
nextNS.state.CHARACTER_DATA.bankSnapshot.checksum='00000000'
ok(not nextAPI.RestoreBankSnapshot(),'tampered cache rejected')
bag,bank,live,cached=nextAPI.CountItemInventory(12345)
ok(bag==25 and bank==0 and not cached,'rejected cache not used')
-- A user's other character cannot load the snapshot even if copied there.
nextNS.state.DB.activeCharacterKey='Realm::Other'
nextNS.state.CHARACTER_DATA={bankSnapshot=record}
ok(not nextAPI.RestoreBankSnapshot(),'character-scoped checksum')
-- Incomplete bank load must not overwrite previous valid snapshot.
nextNS.state.DB.activeCharacterKey='Realm::Tester'
nextNS.state.CHARACTER_DATA=ns.state.CHARACTER_DATA
local preservedPayload = nextNS.state.CHARACTER_DATA.bankSnapshot.payload
shown=true
C_Container.GetContainerNumSlots=function(bag) if bag==-1 then return nil end return containers[bag] and #containers[bag] or 0 end
ok(nextAPI.ScanOpenBank()==nil,'incomplete scan refused')
ok(nextNS.state.CHARACTER_DATA.bankSnapshot.payload==preservedPayload,'incomplete scan preserves snapshot')
print('PASS: bank counts, cache/reload, transfers, checksum, isolation, incomplete scan')
