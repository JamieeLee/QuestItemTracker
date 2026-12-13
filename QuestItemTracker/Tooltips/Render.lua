-- QITF / Tooltips/Render.lua: owns tooltips responsibilities.
local addonName, NS = ...
assert(type(NS) == "table", "QIT requires WoW's addon namespace")
local ItemDB = NS.LibQuestieDB and NS.LibQuestieDB.Item
local S = assert(NS.state, "QIT Core/History.lua must load first")
local api = assert(NS.api)
local SafeCall = assert(api.SafeCall, "QIT load order: SafeCall")
local GetActiveQuestMap = assert(api.GetActiveQuestMap, "QIT load order: GetActiveQuestMap")
local IsQuestCompleted = assert(api.IsQuestCompleted, "QIT load order: IsQuestCompleted")
local IsRepeatableQuest = assert(api.IsRepeatableQuest, "QIT load order: IsRepeatableQuest")
local GetItemName = assert(api.GetItemName, "QIT load order: GetItemName")
local CountItemInventory = assert(api.CountItemInventory, "QIT load order: CountItemInventory")
local FormatBankLastChecked = assert(api.FormatBankLastChecked, "QIT load order: FormatBankLastChecked")
local AddAssociation = assert(api.AddAssociation, "QIT load order: AddAssociation")
local LookupItemDuringIndex = assert(api.LookupItemDuringIndex, "QIT load order: LookupItemDuringIndex")
local AddRewardProvenance = assert(api.AddRewardProvenance, "QIT load order: AddRewardProvenance")
local NativeBagQuestInfo = assert(api.NativeBagQuestInfo, "QIT load order: NativeBagQuestInfo")
local ActiveObjectiveMatches = assert(api.ActiveObjectiveMatches, "QIT load order: ActiveObjectiveMatches")
local IsQuestRepeatableByID = assert(api.IsQuestRepeatableByID, "QIT load order: IsQuestRepeatableByID")
local IsSeasonalQuestByID = assert(api.IsSeasonalQuestByID, "QIT load order: IsSeasonalQuestByID")
local QuestNameColor = assert(api.QuestNameColor, "QIT load order: QuestNameColor")
local GetQuestLevel = assert(api.GetQuestLevel, "QIT load order: GetQuestLevel")
local IsQuestStarterOnly = assert(api.IsQuestStarterOnly, "QIT load order: IsQuestStarterOnly")
local IsInformationalOnly = assert(api.IsInformationalOnly, "QIT load order: IsInformationalOnly")
local GetQuestStatus = assert(api.GetQuestStatus, "QIT load order: GetQuestStatus")
local QuestDBName = assert(api.QuestDBName, "QIT load order: QuestDBName")
local RecordItem = assert(api.RecordItem, "QIT load order: RecordItem")
local AssessItemRetention = assert(api.AssessItemRetention, "QIT load order: AssessItemRetention")
local GetTooltipItem = assert(api.GetTooltipItem, "QIT load order: GetTooltipItem")
local SettingEnabled = assert(api.SettingEnabled, "QIT load order: SettingEnabled")
local InventoryDisplayMode = assert(api.InventoryDisplayMode, "QIT load order: InventoryDisplayMode")
local QuestMatchesPlayerEligibility = assert(api.QuestMatchesPlayerEligibility, "QIT load order: QuestMatchesPlayerEligibility")
local QuestTurnInDetails = assert(api.QuestTurnInDetails, "QIT load order: QuestTurnInDetails")
local ClosestFactionTurnIn = assert(api.ClosestFactionTurnIn, "QIT load order: ClosestFactionTurnIn")
local ClearTurnInHover = assert(api.ClearTurnInHover, "QIT load order: ClearTurnInHover")
local ClearShiftPinHints = assert(api.ClearShiftPinHints, "QIT load order: ClearShiftPinHints")
local ShowShiftPinHint = assert(api.ShowShiftPinHint, "QIT load order: ShowShiftPinHint")
local IsShiftPinHintEligible = assert(api.IsShiftPinHintEligible, "QIT load order: IsShiftPinHintEligible")

-- Center a wrapped location's zone beneath the NPC name, not beneath
-- the "Closest (continent):" label. Measure the colored first-line prefix
-- with the same font as the rendered line so proportional fonts align cleanly.
local locationMeasurers = setmetatable({}, { __mode = "k" })

local function CenterLocationZone(tooltip, firstLineIndex, zoneLineIndex, prefix)
    if type(_G) ~= "table" then return end
    local tooltipName = SafeCall(tooltip.GetName, tooltip)
    if type(tooltipName) ~= "string" or tooltipName == "" then return end
    local firstLine = _G[tooltipName .. "TextLeft" .. tostring(firstLineIndex)]
    local zoneLine = _G[tooltipName .. "TextLeft" .. tostring(zoneLineIndex)]
    if not firstLine or not zoneLine then return end

    local fullWidth = tonumber(SafeCall(firstLine.GetStringWidth, firstLine))
    local font, size, flags = SafeCall(firstLine.GetFont, firstLine)
    if not fullWidth or not font then return end

    local measurer = locationMeasurers[tooltip]
    if not measurer and type(tooltip.CreateFontString) == "function" then
        measurer = SafeCall(tooltip.CreateFontString, tooltip, nil, "OVERLAY")
        if measurer then locationMeasurers[tooltip] = measurer end
    end
    if not measurer then return end
    SafeCall(measurer.SetFont, measurer, font, size, flags)
    SafeCall(measurer.SetText, measurer, prefix)
    local prefixWidth = tonumber(SafeCall(measurer.GetStringWidth, measurer))
    SafeCall(measurer.Hide, measurer)
    if not prefixWidth then return end

    local nameWidth = math.max(1, fullWidth - prefixWidth)
    local point, relativeTo, relativePoint, x, y
    local ok
    ok, point, relativeTo, relativePoint, x, y = pcall(zoneLine.GetPoint, zoneLine, 1)
    if not ok then return end
    SafeCall(zoneLine.ClearAllPoints, zoneLine)
    SafeCall(zoneLine.SetWidth, zoneLine, nameWidth)
    SafeCall(zoneLine.SetJustifyH, zoneLine, "CENTER")
    SafeCall(zoneLine.SetPoint, zoneLine, point or "TOPLEFT",
        relativeTo or tooltip, relativePoint or "TOPLEFT",
        (tonumber(x) or 0) + prefixWidth, tonumber(y) or 0)
end

-- Keep long NPC names intact. The zone gets its own line and is centered
-- directly beneath the NPC name, while preserving the regular turn-in layout.
local function AddLocationDetailLine(tooltip, addLine, indent, label, place, centerZone)
    local split = string.find(place, " — ", 1, true)
    local npc = split and string.sub(place, 1, split - 1)
    local zone = split and string.sub(place, split + #" — ")
    if npc and zone and (#npc + #zone + #label + 2) >= 36 then
        local prefix = indent .. label .. ": "
        local firstLineIndex = addLine(indent .. "|cffabb1b7" .. label .. ": |r|cffdecfb9"
            .. npc .. "|r", 0.8, 0.8, 0.8, true)
        local zoneText = centerZone and zone or (indent .. "         " .. zone)
        -- The live tooltip centers the city under the NPC; the separate
        -- pinned capture retains the original indented location layout.
        local capturedZoneText = centerZone
            and (indent .. "         |cffdecfb9" .. zone .. "|r") or nil
        local zoneLineIndex = addLine("|cffdecfb9" .. zoneText .. "|r",
            0.8, 0.8, 0.8, true, nil, capturedZoneText)
        if centerZone and firstLineIndex and zoneLineIndex then
            CenterLocationZone(tooltip, firstLineIndex, zoneLineIndex, prefix)
        end
    else
        addLine(indent .. "|cffabb1b7" .. label .. ": |r|cffdecfb9"
            .. place .. "|r", 0.8, 0.8, 0.8, true)
    end
end

local function AddTooltipLines(tooltip, data, explicitItemID)
    if not tooltip or type(tooltip.AddLine) ~= "function" then return false end
    local itemID, itemName = GetTooltipItem(tooltip, data, explicitItemID)
    if not itemID then
        SafeCall(ClearShiftPinHints, tooltip)
        return false
    end
    -- Typed and legacy hooks can both fire for the same item. Preserve the
    -- existing inline Shift glyph when the tooltip is already decorated.
    if S.decoratedTooltips[tooltip] == itemID then return true end
    SafeCall(ClearShiftPinHints, tooltip)

    -- Merge verified quest uses from the index, fast candidates, and native
    -- active quest data before evaluating KEEP/DELETE. A missing reverse link
    -- does not prove that an item has no quest uses.
    local activeMap, questLogReliable = GetActiveQuestMap()
    local indexed = S.itemQuestIndex[itemID]
    local partial = not S.dbIndexReady
    local matches = {}
    if type(indexed) == "table" then
        for questID, entry in pairs(indexed) do
            for source in pairs(entry.sources or {}) do
                AddAssociation(matches, questID, source, entry.required)
            end
        end
    end
    if partial then
        local early = LookupItemDuringIndex(itemID, activeMap)
        for questID, entry in pairs(early or {}) do
            for source in pairs(entry.sources or {}) do
                AddAssociation(matches, questID, source, entry.required)
            end
        end
    end

    -- ItemDB.startQuest is a direct, documented lookup even if QuestDB's
    -- startedBy[3] reverse link is absent.
    local startQuest = tonumber(SafeCall(ItemDB and ItemDB.startQuest, itemID))
    if startQuest and startQuest > 0 then
        AddAssociation(matches, startQuest, "database quest starter")
    end
    -- Reward links exist on ItemDB rather than QuestDB. Show only provenance.
    AddRewardProvenance(itemID, matches)

    local itemNameResolved, nameKnown = GetItemName(itemID, itemName)
    -- The live objective fallback can only rule out a match when both
    -- names are readable. Keep verified associations even when it cannot.
    local objectiveNamesReliable = true
    for _, quest in pairs(activeMap) do
        for _, objective in ipairs(quest.objectives or {}) do
            if objective.type == "item" and (not nameKnown
                or type(objective.text) ~= "string" or not string.find(objective.text, "%S")) then
                objectiveNamesReliable = false
            end
        end
    end
    if nameKnown then ActiveObjectiveMatches(itemNameResolved, activeMap, matches) end

    -- Always consider native bag metadata: one item may belong to multiple
    -- active quests, including a custom quest absent from QuestieDB. Only
    -- accept the native quest ID if the player's live quest log confirms it.
    local native = {}
    NativeBagQuestInfo(itemID, native)
    for questID in pairs(native) do
        if activeMap[questID] then
            AddAssociation(matches, questID, "native bag metadata")
        end
    end

    -- Filter before displaying quests AND before the retention recommendation.
    -- An Alliance-only quest must not make a Horde player keep a useless item.
    for questID in pairs(matches) do
        if not QuestMatchesPlayerEligibility(questID, activeMap) then
            matches[questID] = nil
        end
    end
    if not next(matches) then
        S.qitCaptures[tooltip] = nil
        return false
    end
    ClearTurnInHover(tooltip)

    local bags, bank, bankVisible, bankCached, bankCheckedAt, carryingReliable = CountItemInventory(itemID)
    local carryingText = carryingReliable and tostring(bags) or "unavailable"
    local ids, names = {}, {}
    for questID in pairs(matches) do
        ids[#ids + 1] = questID
        names[questID] = string.lower((activeMap[questID] and activeMap[questID].title)
            or QuestDBName(questID))
    end
    table.sort(ids, function(a, b)
        if names[a] == names[b] then return a < b end
        return names[a] < names[b]
    end)

    RecordItem(itemID, itemNameResolved, matches)
    -- Mark this tooltip before rendering: Show() may invoke tooltip hooks again.
    S.decoratedTooltips[tooltip] = itemID

    -- Capture QITF-authored lines as they are rendered, not by scraping
    -- GameTooltip's recycled native fontstrings after the fact.
    local capture = { itemID = itemID, lines = {}, hoverRows = {} }
    local function AddCapturedLine(text, red, green, blue, wrap, withoutIDs, capturedText)
        tooltip:AddLine(text, red, green, blue, wrap)
        -- Keep a semantic ID-free alternative for the separate pinned view.
        -- false means this line consists entirely of technical identifiers;
        -- a string preserves the non-ID status portion of a combined line.
        -- capturedText lets a live-only compact cue leave the pinned panel's
        -- original, carefully spaced quest row untouched.
        capture.lines[#capture.lines + 1] = {
            text = capturedText or text, r = red, g = green, b = blue, wrap = wrap,
            withoutIDs = withoutIDs,
        }
        return SafeCall(tooltip.NumLines, tooltip)
    end
    -- Native item text already has its own spacing. Adding a blank line here
    -- creates an exaggerated gap under the item name and on the pinned copy.
    -- Weathered copper separates QITF branding from reagent blue, bag-count
    -- green and the options panel's gold trim.
    AddCapturedLine("|cffc88b73Quest Item Tracker Forever|r")
    if SettingEnabled("showIDs") then
        AddCapturedLine("Item ID: " .. itemID, 0.75, 0.75, 0.75, nil, false)
    end
    -- The pinned panel reuses this compact summary. Only carried items
    -- contribute to quest progress; a closed bank is not an empty bank.
    if InventoryDisplayMode() == "all" then
        if bankVisible then
            local owned = carryingReliable and (" | Owned: " .. (bags + bank)) or ""
            AddCapturedLine("Carrying " .. carryingText .. "  (Bank: " .. bank
                .. owned .. ")", 0.75, 0.9, 0.75)
        elseif bankCached then
            local estimate = carryingReliable and (" | Est. owned: " .. (bags + bank)) or ""
            AddCapturedLine("Carrying " .. carryingText .. "  (Bank: " .. bank
                .. " cached" .. estimate .. ")", 0.75, 0.9, 0.75)
            AddCapturedLine("Bank last checked: " .. FormatBankLastChecked(bankCheckedAt),
                0.65, 0.68, 0.7)
        else
            AddCapturedLine("Carrying " .. carryingText .. "  (Bank: not checked)",
                0.75, 0.9, 0.75)
        end
    elseif InventoryDisplayMode() == "bags" then
        AddCapturedLine("Carrying " .. carryingText, 0.75, 0.9, 0.75)
    end
    -- Hide counts changes presentation only. Scans, quest progress and
    -- KEEP/DELETE logic are identical for all three choices.

    local recommendation, recommendationColor, retentionKind = AssessItemRetention(matches, activeMap)
    -- Incomplete database, quest log, or objective-name evidence cannot
    -- establish that all remaining item uses are known.
    if (partial or questLogReliable == false or not objectiveNamesReliable) and recommendation
        and string.find(recommendation, "SAFE TO DELETE", 1, true) then
        recommendation = nil
    end
    if recommendation then
        -- Actionable, self-explanatory recommendations need only the label:
        -- the associated quest rows explain why. Keep caveats on ambiguous
        -- or destructive decisions such as REVIEW and SAFE TO DELETE.
        local separator = string.find(recommendation, " — ", 1, true)
        if separator then
            local decision = string.sub(recommendation, 1, separator - 1)
            if retentionKind == "needed" or retentionKind == "keep" then
                AddCapturedLine(recommendationColor .. decision .. "|r",
                    0.9, 0.9, 0.9, true)
            else
                local explanation = string.sub(recommendation, separator)
                AddCapturedLine(recommendationColor .. decision .. "|r|cffd8dee8"
                    .. explanation .. "|r", 0.9, 0.9, 0.9, true)
            end
        else
            AddCapturedLine(recommendationColor .. recommendation .. "|r", 0.9, 0.9, 0.9, true)
        end
    end

    -- Build a display-only layout from the already-filtered matches. Grouped
    -- headings avoid repeating the same REPEATABLE / GREY label per quest.
    -- Retention and per-quest status calculations above remain authoritative.
    local activeCount, futureCount, completedCount = 0, 0, 0
    local ordinaryQuests, repeatableQuests, seasonalQuests, lowLevelQuests, factionTurnIns = {}, {}, {}, {}, {}
    local showTurnIn = SettingEnabled("showTurnInDetails")
    local withCoordinates = showTurnIn and SettingEnabled("showTurnInCoordinates")
    for _, questID in ipairs(ids) do
        local entry = matches[questID]
        local active = activeMap[questID]
        local status, color = GetQuestStatus(questID, entry, activeMap)

        -- Informational reward/event links do not count as future quest USES.
        if not IsInformationalOnly(entry) then
            if active and not IsQuestStarterOnly(entry) then
                activeCount = activeCount + 1
            elseif IsQuestRepeatableByID(questID) or not IsQuestCompleted(questID) then
                futureCount = futureCount + 1
            else
                completedCount = completedCount + 1
            end
        end

        local row = {
            id = questID,
            entry = entry,
            name = (active and active.title) or QuestDBName(questID),
            level = GetQuestLevel(questID, active),
            status = status,
            color = color,
            seasonal = IsSeasonalQuestByID(questID),
            turnIns = showTurnIn and QuestTurnInDetails(questID, withCoordinates) or nil,
            rewardOrigin = IsInformationalOnly(entry)
                and (entry.sources or {})["database quest reward"],
        }
        if row.seasonal then
            -- Show the seasonal marker above this quest without hiding it in
            -- the ordinary repeatable group. The quest can still be repeatable.
            seasonalQuests[#seasonalQuests + 1] = row
        elseif not IsInformationalOnly(entry) and
            (IsQuestRepeatableByID(questID) or (active and IsRepeatableQuest(active))) then
            repeatableQuests[#repeatableQuests + 1] = row
        elseif status == "FUTURE USE · GREY QUEST" then
            lowLevelQuests[#lowLevelQuests + 1] = row
        elseif not IsInformationalOnly(entry) and
            string.find(row.name, "^A Donation of ") then
            -- City cloth quartermasters share donation titles across faction quests.
            factionTurnIns[#factionTurnIns + 1] = row
        else
            ordinaryQuests[#ordinaryQuests + 1] = row
        end
    end

    local showIDs = SettingEnabled("showIDs")
    local showLevels = SettingEnabled("showQuestLevels")

    -- Multiple distinct faction/city quests can share the same title and level
    -- (for example five separate "A Donation of Wool" quests). Compact only
    -- equivalent presentation rows; never merge underlying IDs, statuses,
    -- requirements or retention/matching decisions.
    local function CompactQuestRows(rows)
        local compact, byKey = {}, {}
        for _, row in ipairs(rows) do
            local entry = row.entry or {}
            local key = table.concat({
                row.name or "",
                tostring(row.level or ""),
                row.status or "",
                row.color or "",
                row.rewardOrigin and "reward" or "ordinary",
                row.seasonal and "seasonal" or "ordinary",
                tostring(entry.required or ""),
                tostring(entry.detail or ""),
            }, "\031")
            local existing = byKey[key]
            if existing then
                existing.ids[#existing.ids + 1] = row.id
                local seen = {}
                for _, location in ipairs(existing.turnIns or {}) do seen[location] = true end
                for _, location in ipairs(row.turnIns or {}) do
                    if not seen[location] then
                        existing.turnIns = existing.turnIns or {}
                        existing.turnIns[#existing.turnIns + 1] = location
                        seen[location] = true
                    end
                end
            else
                row.ids = { row.id }
                compact[#compact + 1] = row
                byKey[key] = row
            end
        end
        return compact
    end

    local crowded = #ids >= 3
    local hoverRows = {}
    local function ShowQuestRow(row, grouped)
        local indent = grouped and "    " or "  "
        local nameIndent = grouped and "  " or ""
        local nameLine = nameIndent .. QuestNameColor(row.level)
            .. (row.rewardOrigin and "Reward from: " or "") .. row.name .. "|r"
        local pinnedNameLine = nameLine
        local hasShiftHint = IsShiftPinHintEligible(grouped, #row.ids)
        if showLevels then
            local levelText = "  (" .. (row.level and ("Level " .. row.level) or "Level unknown") .. ")"
            nameLine = nameLine .. levelText
            pinnedNameLine = pinnedNameLine .. levelText
        end
        if #row.ids > 1 then
            local questCountText = "|cff95a9b8(" .. #row.ids .. " quests)|r"
            -- Keep the normal two-space rhythm everywhere except the one live
            -- row that needs room for the Shift glyph. The pinned panel keeps
            -- the original spacing regardless of this tooltip-only adjustment.
            nameLine = nameLine .. (hasShiftHint and " " or "  ") .. questCountText
            pinnedNameLine = pinnedNameLine .. "  " .. questCountText
        end
        AddCapturedLine(nameLine, nil, nil, nil, nil, nil,
            hasShiftHint and pinnedNameLine or nil)
        -- Capture the actual quest row before optional closest-location lines
        -- are appended. Native and pinned hover targets must agree.
        local questLine = SafeCall(tooltip.NumLines, tooltip)
        if questLine and IsShiftPinHintEligible(grouped, #row.ids) then
            SafeCall(ShowShiftPinHint, tooltip, questLine)
        end
        local questCaptureLine = #capture.lines
        if grouped == "faction" and #row.ids >= 2 then
            local nearest = ClosestFactionTurnIn(row)
            if nearest then
                AddLocationDetailLine(tooltip, AddCapturedLine, indent,
                    "Closest (continent)", nearest, true)
            end
        end
        if row.turnIns and #row.turnIns > 0 then
            -- A single quest may still have three or more valid finishers.
            -- Keep a compact inline summary and reveal the full list on hover.
            if (crowded or #row.turnIns > 2) and questLine then
                hoverRows[#hoverRows + 1] = {
                    line = questLine, captureLine = questCaptureLine,
                    title = row.name, destinations = row.turnIns,
                }
            end
            if not crowded then
                local place = row.turnIns[1]
                if #row.turnIns == 2 then
                    place = place .. " / " .. row.turnIns[2]
                elseif #row.turnIns > 2 then
                    place = place .. " (+" .. (#row.turnIns - 1) .. " other locations)"
                end
                AddLocationDetailLine(tooltip, AddCapturedLine, indent, "Turn in", place)
            end
        end

        local status = row.status
        if grouped == "repeatable" then
            -- The heading already tells the player these quests repeat.
            if status == "REPEATABLE QUEST" then
                status = nil
            elseif status == "REPEATABLE · COMPLETED BEFORE" then
                status = nil
            elseif status == "NEEDED · REPEATABLE" then
                status = "NEEDED NOW"
            elseif status == "REPEATABLE — KEEP FOR NEXT TIME" then
                status = "KEEP FOR NEXT TIME"
            end
        elseif grouped == "lowLevel" and status == "FUTURE USE · GREY QUEST" then
            -- One low-level heading replaces every repeated GREY QUEST line.
            status = nil
        end
        -- Item-level NEEDED already conveys ordinary active-quest status.
        -- Preserve distinct states like READY TO TURN IN, including when
        -- duplicate statuses are omitted from the independent pinned panel.
        if retentionKind == "needed" then
            if status == "NEEDED NOW" then
                status = nil
            elseif status == "NEEDED · REPEATABLE" then
                -- Seasonal repeatables may not use the REPEATABLE QUESTS group.
                status = "REPEATABLE"
            end
        end
        -- Future-quest boilerplate was retired; current statuses stay visible.
        if status == "FUTURE USE · GREY QUEST" then
            status = "GREY QUEST"
        elseif status == "FUTURE QUEST" or status == "FUTURE USE · ABANDONED" then
            status = nil
        end
        if status or showIDs then
            local statusLine = status and (indent .. status) or indent
            if showIDs then
                local idsText = #row.ids > 1
                    and ("Quest IDs: " .. table.concat(row.ids, ", "))
                    or ("Quest ID: " .. row.id)
                statusLine = statusLine .. (status and "  |  " or "") .. idsText
            end
            local withoutIDs
            if showIDs then
                withoutIDs = status and (indent .. status) or false
            end
            AddCapturedLine(statusLine, 0.78, 0.78, 0.78, nil, withoutIDs)
        end

        local entry = row.entry
        if entry.required and entry.required > 0 and not IsInformationalOnly(entry) then
            AddCapturedLine(indent .. "Have " .. (carryingReliable and bags or "?")
                .. " / Need " .. entry.required, 0.75, 0.9, 0.75)
        elseif entry.detail then
            AddCapturedLine(indent .. entry.detail, 0.7, 0.7, 0.7, true)
        end
    end

    if #seasonalQuests > 0 then
        AddCapturedLine("|cffff992f— SEASONAL QUEST —|r")
        for _, row in ipairs(CompactQuestRows(seasonalQuests)) do ShowQuestRow(row, "seasonal") end
    end
    for _, row in ipairs(CompactQuestRows(ordinaryQuests)) do ShowQuestRow(row, nil) end
    if #factionTurnIns > 0 then
        -- A restrained faction accent makes this heading distinct from the
        -- cyan addon header and from red/orange/yellow quest difficulty text.
        -- The player's faction is already detected by the existing filter;
        -- this is purely presentation and must not alter which quests appear.
        local faction = SafeCall(UnitFactionGroup, "player")
        local headingColor = "|cffc7b497" -- neutral parchment fallback
        if faction == "Horde" then
            headingColor = "|cffcf8088" -- weathered Horde crimson
        elseif faction == "Alliance" then
            headingColor = "|cff889ee0" -- Alliance blue with violet undertone
        end
        AddCapturedLine(headingColor .. "FACTION TURN-INS|r")
        for _, row in ipairs(CompactQuestRows(factionTurnIns)) do ShowQuestRow(row, "faction") end
    end
    if #repeatableQuests > 0 then
        -- Subdued lavender differentiates repeatables from crafting reagents.
        AddCapturedLine("REPEATABLE QUESTS", 189 / 255, 156 / 255, 222 / 255)
        for _, row in ipairs(CompactQuestRows(repeatableQuests)) do ShowQuestRow(row, "repeatable") end
    end
    if #lowLevelQuests > 0 then
        AddCapturedLine("LOW-LEVEL QUESTS", 0.6, 0.72, 0.84)
        for _, row in ipairs(CompactQuestRows(lowLevelQuests)) do ShowQuestRow(row, "lowLevel") end
    end

    if partial and S.dbIndexFailed and not S.dbIndexRunning then
        AddCapturedLine("Quest data incomplete; item advice limited.", 0.7, 0.8, 1, true)
    elseif partial then
        AddCapturedLine("Checking remaining quests...", 0.7, 0.8, 1, true)
    elseif questLogReliable == false then
        AddCapturedLine("Quest log unavailable; item advice limited.", 0.7, 0.8, 1, true)
    elseif not objectiveNamesReliable
        and retentionKind ~= "needed" and retentionKind ~= "keep" then
        -- Unreadable objectives elsewhere in the quest log prevent a safe
        -- deletion verdict, but do not undermine a confirmed KEEP or NEEDED.
        AddCapturedLine("Active item objectives incomplete; item advice limited.", 0.7, 0.8, 1, true)
    elseif activeCount == 0 and futureCount == 0 and completedCount > 0 then
        AddCapturedLine("No remaining known quest uses.", 0.65, 0.85, 1, true)
    end
    if #hoverRows > 0 then S.turnInHoverRows[tooltip] = hoverRows end
    capture.hoverRows = hoverRows
    S.qitCaptures[tooltip] = capture
    -- The owner/client decides when to Show and reflow the tooltip.
    -- Re-showing here can recurse through another UI's OnShow font skin
    -- and cause clipping or a second round of ID insertion.
    return true
end

api.AddTooltipLines = AddTooltipLines
