-- QITF / Core/Inventory.lua: live inventory and last-verified bank snapshots.
local addonName, NS = ...
assert(type(NS) == "table", "QIT requires WoW's addon namespace")
local S = assert(NS.state, "QIT Core/History.lua must load first")
local api = assert(NS.api)
local SafeCall = assert(api.SafeCall, "QIT load order: SafeCall")

local function GetItemIDFromLink(link)
    if type(link) ~= "string" then return nil end
    local id = string.match(link, "item:(%d+)")
    return id and tonumber(id) or nil
end

-- The display fallback is not a resolved name and must never be used
-- as evidence that an active item objective does not match.
local function GetItemName(itemID, tooltipName)
    if type(tooltipName) == "string" and string.find(tooltipName, "%S") then
        return tooltipName, true
    end
    local name = SafeCall(C_Item and C_Item.GetItemName, itemID)
    if type(name) == "string" and string.find(name, "%S") then return name, true end
    name = SafeCall(GetItemInfo, itemID)
    if type(name) == "string" and string.find(name, "%S") then return name, true end
    return "Item " .. tostring(itemID), false
end

local function IsBankOpen()
    if BankFrame and type(BankFrame.IsShown) == "function" then
        return SafeCall(BankFrame.IsShown, BankFrame) == true
    end
    return false
end

local function ValidItemID(id)
    return type(id) == "number" and id == math.floor(id) and id > 0 and id <= 1000000000
end

local MAX_QUANTITY = 10000000
local MAX_CONTAINER_SLOTS = 500 -- far beyond any genuine WoW bag/bank container
local MAX_RECORDS = 2000
local MAX_ENCODED_BYTES = 120000
local BASE64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

-- This is obfuscation, NOT encryption. It deters casual SavedVariables edits;
-- the file belongs to the player and cannot establish trusted ownership.
local function Encode64(data)
    local parts = {}
    for i = 1, #data, 3 do
        local a, b, c = string.byte(data, i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local x = math.floor(n / 262144) % 64 + 1
        local y = math.floor(n / 4096) % 64 + 1
        local z = math.floor(n / 64) % 64 + 1
        local w = n % 64 + 1
        parts[#parts + 1] = string.sub(BASE64, x, x)
        parts[#parts + 1] = string.sub(BASE64, y, y)
        parts[#parts + 1] = b and string.sub(BASE64, z, z) or "="
        parts[#parts + 1] = c and string.sub(BASE64, w, w) or "="
    end
    return table.concat(parts)
end

local function Decode64(data)
    if type(data) ~= "string" or #data > MAX_ENCODED_BYTES or #data % 4 ~= 0
        or string.find(data, "[^A-Za-z0-9+/=]") then
        return nil
    end
    local parts = {}
    for i = 1, #data, 4 do
        local a, b, c, d = string.sub(data, i, i), string.sub(data, i+1, i+1),
            string.sub(data, i+2, i+2), string.sub(data, i+3, i+3)
        local x = string.find(BASE64, a, 1, true)
        local y = string.find(BASE64, b, 1, true)
        local z = c == "=" and 0 or string.find(BASE64, c, 1, true)
        local w = d == "=" and 0 or string.find(BASE64, d, 1, true)
        if not x or not y or z == nil or w == nil or (c == "=" and d ~= "=")
            or ((c == "=" or d == "=") and i ~= #data - 3) then
            return nil
        end
        local n = (x - 1) * 262144 + (y - 1) * 4096
            + (z == 0 and 0 or (z - 1) * 64) + (w == 0 and 0 or (w - 1))
        parts[#parts + 1] = string.char(math.floor(n / 65536) % 256)
        if c ~= "=" then parts[#parts + 1] = string.char(math.floor(n / 256) % 256) end
        if d ~= "=" then parts[#parts + 1] = string.char(n % 256) end
    end
    return table.concat(parts)
end

-- Adler-32 is deliberately simple and portable to WoW's older Lua runtime.
-- It detects damage / casual edits, but is not a cryptographic signature.
local function Checksum(data)
    local a, b = 1, 0
    for i = 1, #data do
        a = (a + string.byte(data, i)) % 65521
        b = (b + a) % 65521
    end
    return string.format("%04x%04x", b, a)
end

local function PackSnapshot(counts, timestamp)
    local ids, parts = {}, {}
    for id, quantity in pairs(counts) do
        if not ValidItemID(id) or type(quantity) ~= "number" or quantity ~= math.floor(quantity)
            or quantity < 1 or quantity > MAX_QUANTITY then
            return nil
        end
        ids[#ids + 1] = id
        if #ids > MAX_RECORDS then return nil end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        parts[#parts + 1] = tostring(id) .. ":" .. tostring(counts[id])
    end
    return "1|" .. tostring(timestamp) .. "|" .. table.concat(parts, ";")
end

local function UnpackSnapshot(raw)
    if type(raw) ~= "string" then return nil end
    local version, timestamp, entries = string.match(raw, "^(%d+)|(%d+)|(.*)$")
    if version ~= "1" then return nil end
    timestamp = tonumber(timestamp)
    if not timestamp or timestamp < 0 or timestamp ~= math.floor(timestamp) then return nil end
    local now = SafeCall(time)
    if type(now) == "number" and timestamp > now + 86400 then return nil end
    local counts, prevID, count = {}, 0, 0
    if entries ~= "" then
        for entry in string.gmatch(entries .. ";", "(.-);") do
            local idText, qtyText = string.match(entry, "^(%d+):(%d+)$")
            local id, qty = tonumber(idText), tonumber(qtyText)
            if not ValidItemID(id) or id <= prevID or not qty or qty < 1
                or qty ~= math.floor(qty) or qty > MAX_QUANTITY then return nil end
            counts[id] = qty
            prevID, count = id, count + 1
            if count > MAX_RECORDS then return nil end
        end
    end
    -- Canonical re-serialization prevents accepting partially parsed data.
    if PackSnapshot(counts, timestamp) ~= raw then return nil end
    return counts, timestamp
end

local function BankOwner()
    return S.DB and S.DB.activeCharacterKey
end

local function RestoreBankSnapshot()
    S.bankCache = nil
    S.bankLiveCounts = nil
    S.bankScanDirty = true
    S.bankLastScanAt = nil
    local owner = BankOwner()
    local character = S.CHARACTER_DATA
    if type(owner) ~= "string" or type(character) ~= "table" then return false end
    local record = character.bankSnapshot
    if type(record) ~= "table" or record.format ~= 1
        or type(record.payload) ~= "string" or type(record.checksum) ~= "string" then return false end
    local raw = Decode64(record.payload)
    if not raw or Checksum("QITF.bank.v1|" .. owner .. "|" .. raw) ~= record.checksum then
        return false
    end
    local counts, checkedAt = UnpackSnapshot(raw)
    if not counts then return false end
    S.bankCache = {owner = owner, counts = counts, checkedAt = checkedAt}
    return true
end

local function SaveBankSnapshot(counts)
    local owner = BankOwner()
    if type(owner) ~= "string" or type(S.CHARACTER_DATA) ~= "table" then return false end
    local checkedAt = math.floor(SafeCall(time) or 0)
    local raw = PackSnapshot(counts, checkedAt)
    if not raw then return false end
    local payload = Encode64(raw)
    if #payload > MAX_ENCODED_BYTES then return false end
    S.CHARACTER_DATA.bankSnapshot = {
        format = 1,
        payload = payload,
        checksum = Checksum("QITF.bank.v1|" .. owner .. "|" .. raw),
    }
    S.bankCache = {owner = owner, counts = counts, checkedAt = checkedAt}
    return true
end

local function CountItemInContainer(itemID, bagID)
    if not C_Container or type(C_Container.GetContainerNumSlots) ~= "function"
        or type(C_Container.GetContainerItemID) ~= "function" then
        return 0, false
    end
    local slots = SafeCall(C_Container.GetContainerNumSlots, bagID)
    if type(slots) ~= "number" or slots < 0 or slots > MAX_CONTAINER_SLOTS
        or slots ~= math.floor(slots) then
        return 0, false
    end
    local total = 0
    for slot = 1, slots do
        -- Distinguish an empty slot (nil) from an API error (pcall=false).
        local ok, slotItemID = pcall(C_Container.GetContainerItemID, bagID, slot)
        if not ok then return total, false end
        if slotItemID ~= nil then
            local id = tonumber(slotItemID)
            if not ValidItemID(id) then return total, false end
            if id == tonumber(itemID) then
                local infoOk, info = pcall(C_Container.GetContainerItemInfo, bagID, slot)
                local quantity = infoOk and type(info) == "table"
                    and tonumber(info.stackCount) or nil
                -- Missing stack metadata is not evidence for a stack of one.
                if not quantity or quantity < 1 or quantity > MAX_QUANTITY
                    or quantity ~= math.floor(quantity) then
                    return total, false
                end
                total = total + quantity
                if total > MAX_QUANTITY then return total, false end
            end
        end
    end
    return total, true
end

local function ScanOpenBank()
    if not IsBankOpen() or not C_Container
        or type(C_Container.GetContainerNumSlots) ~= "function"
        or type(C_Container.GetContainerItemID) ~= "function"
        or type(C_Container.GetContainerItemInfo) ~= "function" then return nil end
    local main = BANK_CONTAINER or -1
    local mainSlots = SafeCall(C_Container.GetContainerNumSlots, main)
    -- A nil/empty main bank before the server finishes loading is not a valid
    -- empty-bank snapshot. Keep the last known result instead.
    if type(mainSlots) ~= "number" or mainSlots < 1
        or mainSlots > MAX_CONTAINER_SLOTS or mainSlots ~= math.floor(mainSlots) then return nil end
    local counts = {}
    local function scan(bag, slots)
        if slots == nil then slots = SafeCall(C_Container.GetContainerNumSlots, bag) end
        if type(slots) ~= "number" or slots < 0 or slots > MAX_CONTAINER_SLOTS
            or slots ~= math.floor(slots) then return false end
        for slot = 1, slots do
            local ok, rawID = pcall(C_Container.GetContainerItemID, bag, slot)
            if not ok then return false end
            if rawID ~= nil then
                local id = tonumber(rawID)
                if not ValidItemID(id) then return false end
                local infoOk, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
                -- An API error or missing stack metadata means the snapshot
                -- is incomplete; never persist it over verified bank counts.
                local qty = infoOk and type(info) == "table"
                    and tonumber(info.stackCount) or nil
                if type(qty) ~= "number" or qty ~= math.floor(qty)
                    or qty < 1 or qty > MAX_QUANTITY then
                    return false
                end
                counts[id] = (counts[id] or 0) + qty
                if counts[id] > MAX_QUANTITY then return false end
            end
        end
        return true
    end
    if not scan(main, mainSlots) then return nil end
    local first = (NUM_BAG_SLOTS or 4) + 1
    for bag = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do
        if not scan(bag) then return nil end
    end
    if not SaveBankSnapshot(counts) then return nil end
    -- Tooltips may request the same inventory multiple times on one hover.
    -- Keep a live in-memory snapshot; bank events mark it dirty, and a short
    -- fallback poll covers unusual Forever variants that omit slot events.
    S.bankLiveCounts = counts
    S.bankScanDirty = false
    local clock = SafeCall(GetTime) or SafeCall(time)
    S.bankLastScanAt = type(clock) == "number" and clock or nil
    return counts
end

local function InvalidateBankLiveSnapshot()
    S.bankLiveCounts = nil
    S.bankScanDirty = true
    S.bankLastScanAt = nil
end

local function MarkBankSnapshotDirty()
    S.bankScanDirty = true
end

local function FreshBankSnapshot()
    local current = SafeCall(GetTime) or SafeCall(time)
    if S.bankScanDirty or type(S.bankLiveCounts) ~= "table" then
        return ScanOpenBank()
    end
    -- Bank events are not consistently available on all Forever clients.
    if type(current) == "number" and type(S.bankLastScanAt) == "number"
        and (current < S.bankLastScanAt or current - S.bankLastScanAt >= 2) then
        return ScanOpenBank()
    end
    return S.bankLiveCounts
end

-- Return carried count, bank count, bank-is-live, bank-is-cached, checkedAt,
-- and whether the carried count was completely verified.
-- A cached bank never contributes to carried quest progress.
local function CountItemInventory(itemID)
    local bags, bank = 0, 0
    if not C_Container then return bags, bank, false, false, nil, false end
    local carryingReliable = true
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local count, reliable = CountItemInContainer(itemID, bag)
        bags = bags + count
        if not reliable then carryingReliable = false end
    end
    if IsBankOpen() then
        local snapshot = FreshBankSnapshot()
        if snapshot then return bags, snapshot[tonumber(itemID)] or 0, true, false, nil, carryingReliable end
        -- Bank not fully loaded yet: preserve the last verified snapshot.
        local old = S.bankCache
        if old and old.owner == BankOwner() then
            return bags, old.counts[tonumber(itemID)] or 0, false, true, old.checkedAt, carryingReliable
        end
        return bags, bank, false, false, nil, carryingReliable
    end
    -- Even clients missing BANKFRAME_CLOSED can invalidate the former live
    -- view the first time a closed-bank tooltip is drawn.
    if S.bankLiveCounts then InvalidateBankLiveSnapshot() end
    local owner = BankOwner()
    local cached = S.bankCache
    if cached and cached.owner == owner then
        return bags, cached.counts[tonumber(itemID)] or 0, false, true, cached.checkedAt, carryingReliable
    end
    return bags, bank, false, false, nil, carryingReliable
end

local function FormatBankLastChecked(timestamp)
    if type(timestamp) ~= "number" or timestamp <= 0 then return "unknown" end
    return SafeCall(date, "%b %d, %I:%M %p", timestamp) or "unknown"
end

api.GetItemIDFromLink = GetItemIDFromLink
api.GetItemName = GetItemName
api.IsBankOpen = IsBankOpen
api.CountItemInventory = CountItemInventory
api.RestoreBankSnapshot = RestoreBankSnapshot
api.ScanOpenBank = ScanOpenBank
api.InvalidateBankLiveSnapshot = InvalidateBankLiveSnapshot
api.MarkBankSnapshotDirty = MarkBankSnapshotDirty
api.FormatBankLastChecked = FormatBankLastChecked
