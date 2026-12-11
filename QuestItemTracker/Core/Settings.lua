-- QITF / Core/Settings.lua: owns core responsibilities.
local addonName, NS = ...
assert(type(NS) == "table", "QIT requires WoW's addon namespace")
local LibQuestieDB = NS.LibQuestieDB
local QuestDB = LibQuestieDB and LibQuestieDB.Quest
local S = assert(NS.state, "QIT Core/History.lua must load first")
local api = assert(NS.api)
local SafeCall = assert(api.SafeCall, "QIT load order: SafeCall")
local GetItemIDFromLink = assert(api.GetItemIDFromLink, "QIT load order: GetItemIDFromLink")

local function GetTooltipItem(tooltip, data, explicitItemID)
    -- A bag setter supplies a trustworthy itemID even if the client did not
    -- populate GetItem() yet. The typed item callback supplies data.id.
    local explicit = tonumber(explicitItemID)
    if explicit and explicit > 0 then return explicit, nil end
    if type(data) == "table" then
        local dataID = tonumber(data.id) or tonumber(data.itemID)
        if dataID and dataID > 0 then return dataID, nil end
        local linkID = GetItemIDFromLink(data.hyperlink or data.itemLink)
        if linkID then return linkID, nil end
    end
    if tooltip and type(tooltip.GetItem) == "function" then
        local name, link = SafeCall(tooltip.GetItem, tooltip)
        local linkID = GetItemIDFromLink(link)
        if linkID then return linkID, name end
    end
    if tooltip and type(tooltip.GetPrimaryTooltipData) == "function" then
        local primary = SafeCall(tooltip.GetPrimaryTooltipData, tooltip)
        if type(primary) == "table" then
            local itemType = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
            if not itemType or primary.type == itemType then
                local dataID = tonumber(primary.id) or tonumber(primary.itemID)
                if dataID and dataID > 0 then return dataID, nil end
                local linkID = GetItemIDFromLink(primary.hyperlink or primary.itemLink)
                if linkID then return linkID, nil end
            end
        end
    end
    return nil, nil
end

-- Keep the default tooltip focused on player-facing information; technical IDs are opt-in.
local DEFAULT_SETTINGS = {
    showIDs = false,
    showQuestLevels = true,
    inventoryDisplay = "all",
    showTurnInDetails = true,
    showTurnInCoordinates = false,
}
-- Migrate the old checked/unchecked bank-breakdown preference without
-- unexpectedly hiding a player's carried count. Invalid values fail to default.
local function InventoryDisplayMode()
    local settings = S.DB and S.DB.settings or {}
    local mode = settings.inventoryDisplay
    if mode == "all" or mode == "bags" or mode == "off" then return mode end
    if settings.showInventoryBreakdown == false or settings.showInventoryBreakdown == 0 then
        return "bags"
    end
    return "all"
end

local ExternalIDOwner
local function SettingEnabled(key)
    -- When a UI supplies its own ID controls, its presentation takes
    -- precedence. Leave the player's saved QITF preference untouched.
    if key == "showIDs" and ExternalIDOwner() then return false end
    local value = S.DB.settings[key]
    if value == nil and key == "showIDs" then
        return S.DB.settings.showQuestIDs == true
            or S.DB.settings.showItemIDs == true
    end
    if value == nil then return DEFAULT_SETTINGS[key] == true end
    return value == true or value == 1
end

-- QITF only controls the identifiers that QITF itself adds. Modifying
-- another addon's GameTooltipTextLeftN/RightN fontstrings changed their layout
-- and caused clipped Hearthstone/spell descriptions on the Forever client.
-- There is no standard WoW API to identify every third-party tooltip provider.
-- Recognize a provider by a concrete, publicly exposed capability, never by
-- scanning a tooltip's fontstrings or trying to rewrite its ID lines.
ExternalIDOwner = function()
    local ui = _G and _G.EllesmereUI
    if type(ui) == "table" and type(ui.SpellIDOn) == "function" then
        return "EllesmereUI"
    end
    return nil
end

-- QuestieDB exposes race/faction and class masks for the active game flavor.
-- Forever has race bits above 32 (Skyborne), so WoW's 32-bit bit.band
-- would truncate them. Compare one bit at a time using Lua numbers.
local function MasksIntersect(a, b)
    if type(a) ~= "number" or type(b) ~= "number" or a <= 0 or b <= 0 then
        return false
    end
    a, b = math.floor(a), math.floor(b)
    while a > 0 and b > 0 do
        if a % 2 == 1 and b % 2 == 1 then return true end
        a = math.floor(a / 2)
        b = math.floor(b / 2)
    end
    return false
end

local function QuestMatchesPlayerEligibility(questID, activeMap)
    -- An accepted quest is relevant even if the database's gates are stale.
    if activeMap and activeMap[questID] then return true end

    local enum = LibQuestieDB and LibQuestieDB.Enum
    local requiredRaces = SafeCall(QuestDB and QuestDB.requiredRaces, questID)
    if type(requiredRaces) == "number" and requiredRaces > 0 then
        -- First exclude the opposing faction, even if UnitRace has not loaded.
        local faction = SafeCall(UnitFactionGroup, "player")
        local factionMasks = enum and enum.factionRaceMasks
        local factionMask = factionMasks and factionMasks[faction]
        if type(factionMask) == "number" and factionMask > 0
            and not MasksIntersect(requiredRaces, factionMask) then
            return false
        end

        -- Faction eligibility alone is insufficient: a quest can be restricted
        -- to another race on the *same* faction. Use the provider's actual
        -- race-ID mapping (Forever race IDs 95/96 are not bit indices).
        local _, _, raceID = SafeCall(UnitRace, "player")
        local raceMasks = enum and enum.raceMaskById
        local raceMask = raceMasks and raceMasks[raceID]
        if type(raceMask) == "number" and raceMask > 0
            and not MasksIntersect(requiredRaces, raceMask) then
            return false
        end
    end

    local requiredClasses = SafeCall(QuestDB and QuestDB.requiredClasses, questID)
    if type(requiredClasses) == "number" and requiredClasses > 0 then
        local _, classFile, classID = SafeCall(UnitClass, "player")
        local classKeys = enum and enum.classKeys
        -- WoW calls this class DEATHKNIGHT; QuestieDB uses DEATH_KNIGHT.
        local classKey = classFile == "DEATHKNIGHT" and "DEATH_KNIGHT" or classFile
        local classMask = classKeys and classKeys[classKey]
        if type(classMask) ~= "number" and type(classID) == "number"
            and classID >= 1 and classID <= 11 and classID == math.floor(classID) then
            classMask = 2 ^ (classID - 1)
        end
        if type(classMask) == "number" and classMask > 0
            and not MasksIntersect(requiredClasses, classMask) then
            return false
        end
    end

    -- An unrestricted quest stays visible. If player identity or restriction
    -- metadata is temporarily unavailable, do not invent an exclusion.
    return true
end

NS.defaults = DEFAULT_SETTINGS

api.GetTooltipItem = GetTooltipItem
api.SettingEnabled = SettingEnabled
api.InventoryDisplayMode = InventoryDisplayMode
-- ReloadUI itself is a game-wide command. For supported custom UIs we
-- deliberately defer the *button* to their own settings, as a UI preference,
-- not because those UIs prevent the game command from working.
-- Use the same verified EllesmereUI signature as the existing ID control;
-- an unfamiliar UI should never be guessed to own this action.
api.ExternalReloadOwner = function()
    return ExternalIDOwner()
end
api.ExternalIDOwner = ExternalIDOwner
api.QuestMatchesPlayerEligibility = QuestMatchesPlayerEligibility
