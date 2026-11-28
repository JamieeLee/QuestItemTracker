-- Deterministic randomized stress tests: preserve truthfulness under changing
-- inventory/bank snapshots and partial quest-log data.
-- Reproduce a failing round with printed seed and case number.
local seed = tonumber(os.getenv("QIT_STRESS_SEED")) or 20261128
math.randomseed(seed)
local ids = {111, 222, 333, 444}
local function safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
end
local countCases, historyCases = 0, 0

local function exerciseInventory(iteration)
    local visible, now = false, 1795840000 + iteration
    local slots, rows = {}, {}
    local bags = {0, 1, 2, 3, 4, -1, 5, 6, 7, 8, 9, 10, 11}
    for _, bag in ipairs(bags) do
        slots[bag] = bag == -1 and 4 or math.random(0, 6)
        rows[bag] = {}
        for slot = 1, slots[bag] do
            if math.random(1, 5) > 1 then
                rows[bag][slot] = {ids[math.random(#ids)], math.random(1, 70)}
            end
        end
    end
    -- Guarantee an ID and stack in both main bag and main bank, so injected
    -- transient errors actually execute even if random slots were empty.
    slots[0] = math.max(slots[0], 1)
    rows[0][1] = {111, math.random(1, 70)}
    rows[-1][1] = {111, math.random(1, 70)}

    local function total(which, itemID)
        local n = 0
        for _, bag in ipairs(which) do
            for slot = 1, slots[bag] do
                local row = rows[bag][slot]
                if row and row[1] == itemID then n = n + row[2] end
            end
        end
        return n
    end
    local carryBags, bankBags = {0,1,2,3,4}, {-1,5,6,7,8,9,10,11}
    BankFrame = {IsShown = function() return visible end}
    BANK_CONTAINER, NUM_BAG_SLOTS, NUM_BANKBAGSLOTS = -1, 4, 7
    time = function() return now end
    GetTime = function() return iteration * 3 end
    C_Container = {
        GetContainerNumSlots = function(bag) return slots[bag] end,
        GetContainerItemID = function(bag, slot)
            local row = rows[bag][slot]
            return row and row[1]
        end,
        GetContainerItemInfo = function(bag, slot)
            local row = rows[bag][slot]
            return row and {stackCount = row[2]}
        end,
    }
    local ns = {state = {DB = {activeCharacterKey="Forever::Stress"},
        CHARACTER_DATA={}},api = {SafeCall=safe}}
    assert(loadfile("QuestItemTracker/Core/Inventory.lua"))("QuestItemTracker",ns)
    local api = ns.api
    visible = true
    for _, itemID in ipairs(ids) do
        local bag, bank, live, cached, _, reliable = api.CountItemInventory(itemID)
        assert(bag == total(carryBags,itemID) and bank == total(bankBags,itemID)
            and live and not cached and reliable,
            "round "..iteration..": verified bag/bank counts inaccurate for "..itemID)
        countCases = countCases + 1
    end
    local saved = ns.state.CHARACTER_DATA.bankSnapshot
    assert(type(saved)=="table", "round "..iteration..": bank not saved")
    visible = false
    for _, itemID in ipairs(ids) do
        local bag, bank, live, cached, _, reliable = api.CountItemInventory(itemID)
        assert(bag == total(carryBags,itemID) and bank == total(bankBags,itemID)
            and not live and cached and reliable,
            "round "..iteration..": cache disagrees with last verified bank")
        countCases = countCases + 1
    end
    -- An unreadable bag stack cannot be converted to one, even while the bank
    -- remains available. Resume immediately when its metadata returns.
    local originalInfo = C_Container.GetContainerItemInfo
    C_Container.GetContainerItemInfo = function(bag, slot)
        if bag == 0 and slot == 1 then return nil end
        return originalInfo(bag, slot)
    end
    local _, bank, _, cached, _, reliable = api.CountItemInventory(111)
    assert(not reliable and cached and bank == total(bankBags,111),
        "round "..iteration..": transient carrying error corrupted bank/known status")
    countCases = countCases + 1
    C_Container.GetContainerItemInfo = originalInfo
    local carry, _, _, _, _, recovered = api.CountItemInventory(111)
    assert(recovered and carry == total(carryBags,111),
        "round "..iteration..": carrying did not recover")
    countCases = countCases + 1

    -- Fail a bank slot ID read. The previous verified snapshot must survive.
    visible = true
    local originalID = C_Container.GetContainerItemID
    C_Container.GetContainerItemID = function(bag, slot)
        if bag == -1 and slot == 1 then error("transient bank API failure") end
        return originalID(bag, slot)
    end
    api.MarkBankSnapshotDirty()
    local _, fallback, live, cached = api.CountItemInventory(111)
    assert(fallback == total(bankBags,111) and not live and cached
        and ns.state.CHARACTER_DATA.bankSnapshot == saved,
        "round "..iteration..": partial bank scan overwrote verified cache")
    countCases = countCases + 1
    C_Container.GetContainerItemID = originalID
    api.MarkBankSnapshotDirty()
    local _, actual, liveNow, cachedNow = api.CountItemInventory(111)
    assert(actual == total(bankBags,111) and liveNow and not cachedNow,
        "round "..iteration..": bank never recovered from transient API failure")
    countCases = countCases + 1
end

for i=1,180 do exerciseInventory(i) end

local modes = {"missing-row","negative-id","fractional-id","failed-getter",
    "bad-count","valid","valid-header"}
for iteration=1,420 do
    local mode = modes[(iteration-1)%#modes+1]
    local known = {
      [101]={questID=101,title="First active",status="active"},
      [202]={questID=202,title="Second active",status="active"},
      [303]={questID=303,title="Third active",status="active"},
    }
    QuestItemTrackerDB={legacyCharacterDataMigrated=true,
      characters={["Forever::Stress"]={quests=known,events={},items={}}}}
    UnitName=function() return "Stress" end
    GetRealmName=function() return "Forever" end
    date=function() return "2026-11-28" end
    C_QuestLog={
      GetNumQuestLogEntries=function()
        if mode=="bad-count" then return math.huge end
        return mode=="valid-header" and 3 or 2
      end,
      GetInfo=function(index)
        if index==1 then return {questID=101,title="First active",isHeader=false} end
        if mode=="valid-header" then
          if index==2 then return {title="Category",isHeader=true} end
          return {questID=202,title="Second active",isHeader=false}
        end
        if mode=="valid" then return {questID=202,title="Second active",isHeader=false} end
        if mode=="missing-row" then return nil end
        if mode=="negative-id" then return {questID=-1,isHeader=false} end
        if mode=="fractional-id" then return {questID=101.5,isHeader=false} end
        if mode=="failed-getter" then error("incomplete quest update") end
      end,
      GetQuestObjectives=function() return {} end,
      GetAllCompletedQuestIDs=function() return {} end,
      IsQuestFlaggedCompleted=function() return false end,
    }
    local ns={}
    assert(loadfile("QuestItemTracker/Core/History.lua"))("QuestItemTracker",ns)
    ns.api.InitializeCharacterData()
    local active, reliable=ns.api.GetActiveQuestMap()
    local expectedReliable=mode=="valid" or mode=="valid-header"
    assert(reliable==expectedReliable,
        "quest round "..iteration..": unreliable mode "..mode.." became trusted")
    local ok,err=pcall(ns.api.SyncQuestHistory,true)
    assert(ok,"quest round "..iteration..": sync crashed: "..tostring(err))
    assert(known[101].status=="active",
        "quest round "..iteration..": retained quest 101 disappeared")
    assert(known[202].status=="active",
        "quest round "..iteration..": retained quest 202 disappeared")
    assert(known[303].status==(expectedReliable and "abandoned" or "active"),
        "quest round "..iteration..": unverified quest removal after "..mode)
    historyCases=historyCases+1
end
print("STRESS PASS: "..countCases.." inventory/bank checks, "
    ..historyCases.." quest-history scenarios (seed "..seed..")")
