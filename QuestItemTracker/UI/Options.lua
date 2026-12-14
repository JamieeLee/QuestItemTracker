-- QITF / UI/Options.lua: owns ui responsibilities.
local addonName, NS = ...
assert(type(NS) == "table", "QIT requires WoW's addon namespace")
local S = assert(NS.state, "QIT Core/History.lua must load first")
local api = assert(NS.api)
local Print = assert(api.Print, "QIT load order: Print")
local SafeCall = assert(api.SafeCall, "QIT load order: SafeCall")
local AddonVersion = assert(api.AddonVersion, "QIT load order: AddonVersion")
local QuestieDBReady = assert(api.QuestieDBReady, "QIT load order: QuestieDBReady")
local SettingEnabled = assert(api.SettingEnabled, "QIT load order: SettingEnabled")
local InventoryDisplayMode = assert(api.InventoryDisplayMode, "QIT load order: InventoryDisplayMode")
local ExternalIDOwner = assert(api.ExternalIDOwner, "QIT load order: ExternalIDOwner")
local ExternalReloadOwner = assert(api.ExternalReloadOwner, "QIT load order: ExternalReloadOwner")
local DEFAULT_SETTINGS = assert(NS.defaults)
local NewThemeRefresh = assert(api.NewThemeRefresh)

local optionsPanel
S.minimapButton = nil 
local questieDBStatusLight
local diagnosticsPanel
local QIT_STATUS_TEXTURE = "Interface\\AddOns\\QuestItemTracker\\Media\\StatusCircle"

local function SetSolidColor(texture, r, g, b, a)
    if type(texture.SetColorTexture) == "function" then
        texture:SetColorTexture(r, g, b, a)
    else
        texture:SetTexture(r, g, b, a)
    end
end

-- Save the panel's center as offsets from UIParent, rather than absolute
-- screen coordinates. This survives /reload and ordinary UI-scale changes.
-- Missing or invalid SavedVariables fall back to the original centered layout.
local function RestoreOptionsPanelPosition(panel)
    local position = S.DB.settings.optionsPanelPosition
    local x = type(position) == "table" and tonumber(position.x) or nil
    local y = type(position) == "table" and tonumber(position.y) or nil
    if not x or x ~= x or math.abs(x) > 10000 or
        not y or y ~= y or math.abs(y) > 10000 then
        x, y = 0, 45
    end
    panel:ClearAllPoints()
    panel:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

local function SaveOptionsPanelPosition(panel)
    local cx, cy = SafeCall(panel.GetCenter, panel)
    local ux, uy = SafeCall(UIParent and UIParent.GetCenter, UIParent)
    if type(cx) ~= "number" or type(cy) ~= "number" or
        type(ux) ~= "number" or type(uy) ~= "number" then return end

    local panelScale = SafeCall(panel.GetEffectiveScale, panel) or 1
    local parentScale = SafeCall(UIParent.GetEffectiveScale, UIParent) or 1
    if type(panelScale) ~= "number" or type(parentScale) ~= "number" or
        panelScale <= 0 or parentScale <= 0 then return end

    -- GetCenter values are in each frame's own scale. Convert to parent units
    -- before storing offsets for SetPoint relative to UIParent's center.
    local x = (cx * panelScale - ux * parentScale) / parentScale
    local y = (cy * panelScale - uy * parentScale) / parentScale
    if x == x and y == y and math.abs(x) <= 10000 and math.abs(y) <= 10000 then
        S.DB.settings.optionsPanelPosition = { x = x, y = y }
    end
end

-- CurseForge declares QuestieDB as REQUIRED for automatic installation.
-- The WoW TOC uses OptionalDeps instead, because a hard dependency would stop
-- QIT itself from loading when a manual ZIP user forgets QuestieDB; that would
-- make the missing-dependency warning impossible to show.
local function QuestieDBStatus()
    local ready, detail = QuestieDBReady()
    if ready then
        return true, "Quest Item Tracker Forever is ready",
            "QuestieDB: Installed and enabled. It provides the quest information QITF needs."
    end

    local exists = SafeCall(C_AddOns and C_AddOns.DoesAddOnExist, "QuestieDB")
    -- Older client versions may lack DoesAddOnExist; the reason from
    -- GetAddOnInfo distinguishes a missing folder from a disabled addon.
    local reason
    local getInfo = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    if type(getInfo) == "function" then
        local ok, _, _, _, _, infoReason = pcall(getInfo, "QuestieDB")
        if ok then reason = infoReason end
    end

    if exists == false or reason == "MISSING" then
        return false, "Quest Item Tracker Forever needs attention",
            "QuestieDB: Not installed. QITF needs QuestieDB to find quest items. "
                .. "CurseForge normally installs it for you. If you installed QITF "
                .. "from GitHub, install QuestieDB too, then restart or reload WoW."
    end

    local state = SafeCall(C_AddOns and C_AddOns.GetAddOnEnableState, "QuestieDB")
    if state == nil then state = SafeCall(GetAddOnEnableState, "QuestieDB") end
    if reason == "DISABLED" or state == 0 or state == false then
        return false, "Quest Item Tracker Forever needs attention",
            "QuestieDB: Installed but disabled in WoW. "
                .. "Enable QuestieDB in the AddOns list, then reload or restart the game."
    end

    local loaded = SafeCall(C_AddOns and C_AddOns.IsAddOnLoaded, "QuestieDB")
    if loaded == nil then loaded = SafeCall(IsAddOnLoaded, "QuestieDB") end
    if loaded == false then
        return false, "Quest Item Tracker Forever needs attention",
            "QuestieDB: Installed but not loaded. "
                .. "Check that it is enabled in the AddOns list and restart or reload WoW."
    end

    return false, "Quest Item Tracker Forever needs attention",
        "QuestieDB: Not ready. It's not providing the quest information QITF needs. "
            .. "Make sure you have a compatible version installed and enabled, "
            .. "then reload WoW. " .. tostring(detail or "")
end

-- This is informational only. TomTom enables optional read-only nearest
-- hints; unavailable navigation must never turn the required QuestieDB light
-- red or interfere with normal quest-finisher information.
local function TomTomStatus()
    if type(TomTom) == "table" then
        return "Available",
            "Closest hints appear where known turn-in positions can be compared.", true
    end

    local exists = SafeCall(C_AddOns and C_AddOns.DoesAddOnExist, "TomTom")
    local getInfo = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local infoName, reason
    if type(getInfo) == "function" then
        local ok, name, _, _, _, infoReason = pcall(getInfo, "TomTom")
        if ok then infoName, reason = name, infoReason end
    end
    if exists == false or reason == "MISSING"
        or (exists == nil and type(getInfo) == "function" and not infoName) then
        return "Not installed", "Optional; normal quest turn-ins still work.", false
    end

    -- A global enable-state query can return 1 ("some characters"), even
    -- while TomTom is disabled for this character. Query the player's
    -- character first, using the proper namespaced/legacy argument order.
    local character = SafeCall(UnitGUID, "player") or SafeCall(UnitName, "player")
    local state
    if character then
        state = SafeCall(C_AddOns and C_AddOns.GetAddOnEnableState,
            "TomTom", character)
        if state == nil then
            state = SafeCall(GetAddOnEnableState, character, "TomTom")
        end
    end
    if state == nil then
        state = SafeCall(C_AddOns and C_AddOns.GetAddOnEnableState, "TomTom")
        if state == nil then
            state = SafeCall(GetAddOnEnableState, nil, "TomTom")
        end
    end
    if reason == "DISABLED" or state == 0 or state == false then
        return "Disabled", "Enable TomTom in AddOns and reload for closest hints.", false
    end

    local loaded = SafeCall(C_AddOns and C_AddOns.IsAddOnLoaded, "TomTom")
    if loaded == nil then loaded = SafeCall(IsAddOnLoaded, "TomTom") end
    if loaded == true then
        -- The addon may report loaded before its public API is available.
        return "Not active", "TomTom's navigation API is unavailable; try reloading.", false
    end
    if state == 2 then
        return "Not loaded", "TomTom is enabled but not running; try reloading.", false
    end
    -- A global state of 1 means enabled for SOME characters, not necessarily
    -- the current one. Do not mistake that or missing API results for enabled.
    return "Unavailable", "Check TomTom in AddOns, then reload for closest hints.", false
end

local function UpdateQuestieDBStatusLight()
    if not questieDBStatusLight then return end
    local dot = questieDBStatusLight.dot
    if not dot or type(dot.SetVertexColor) ~= "function" then return end
    local ready = QuestieDBStatus()
    -- This is a real circular texture with a transparent background. Font
    -- symbols like "●" can become empty squares in Forever's UI font.
    dot:SetVertexColor(
        ready and 0.24 or 1,
        ready and 0.92 or 0.28,
        ready and 0.45 or 0.28,
        1
    )
end

-- Advanced tools stay separate from the ordinary settings layout. Each
-- button invokes the existing /qit handler rather than duplicating logic.
-- The panel is created only when a player clicks the dependency light.
local function CreateDiagnosticsPanel(parent)
    if diagnosticsPanel then return diagnosticsPanel end
    if not UIParent or type(CreateFrame) ~= "function" then return nil end

    local panel = CreateFrame("Frame", "QITDiagnosticsPanel", parent)
    panel:SetSize(340, 350)
    panel:SetPoint("LEFT", parent, "RIGHT", 12, 0)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)

    local border = panel:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    SetSolidColor(border, 0.42, 0.33, 0.20, 0.98)
    local background = panel:CreateTexture(nil, "BORDER")
    background:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -2)
    background:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -2, 2)
    SetSolidColor(background, 0.055, 0.052, 0.047, 0.98)
    local band = panel:CreateTexture(nil, "ARTWORK")
    band:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    band:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -3, -3)
    band:SetHeight(43)
    SetSolidColor(band, 0.125, 0.101, 0.072, 0.96)
    local RefreshTheme = NewThemeRefresh(panel, function(visible)
        for _, texture in ipairs({ border, background, band }) do
            if visible then texture:Show() else texture:Hide() end
        end
    end)

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -15)
    title:SetText("Advanced Diagnostics")
    if type(title.SetTextColor) == "function" then
        title:SetTextColor(1, 0.82, 0.41, 1)
    end

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() panel:Hide() end)

    local questStatus = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    questStatus:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -62)
    local indexStatus = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    indexStatus:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -83)
    local tomTomStatus = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tomTomStatus:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -104)

    local description = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -139)
    description:SetText("Select a tool to print its results in chat.")
    if type(description.SetTextColor) == "function" then
        description:SetTextColor(0.79, 0.75, 0.67, 1)
    end

    local actions = {
        {label = "Database / APIs", command = "db"},
        {label = "Active quests", command = "quests"},
        {label = "Completed quests", command = "completed"},
        {label = "Quest history", command = "history"},
        {label = "Tracked items", command = "items"},
        {label = "Scan bags", command = "scan"},
        {label = "Pin status", command = "pin"},
        {label = "Refresh history", command = "import"},
    }
    for i, action in ipairs(actions) do
        local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        button:SetSize(148, 27)
        local col = (i - 1) % 2
        local row = math.floor((i - 1) / 2)
        button:SetPoint("TOPLEFT", panel, "TOPLEFT", 18 + col * 156, -171 - row * 36)
        button:SetText(action.label)
        button.diagnosticCommand = action.command
        button:SetScript("OnClick", function()
            local handler = SlashCmdList and SlashCmdList.QUESTITEMTRACKER
            if type(handler) == "function" then handler(action.command) end
        end)
    end

    local footer = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    footer:SetPoint("BOTTOM", panel, "BOTTOM", 0, 13)
    footer:SetText("Slash commands remain available with /qit.")
    if type(footer.SetTextColor) == "function" then
        footer:SetTextColor(0.63, 0.60, 0.54, 1)
    end

    panel:SetScript("OnShow", function()
        RefreshTheme()
        local ready = QuestieDBStatus()
        questStatus:SetText("QuestieDB: " .. (ready and "Ready" or "Needs attention"))
        if type(questStatus.SetTextColor) == "function" then
            questStatus:SetTextColor(ready and 0.36 or 1,
                ready and 0.88 or 0.48, ready and 0.51 or 0.43, 1)
        end
        local indexText = S.dbIndexReady and "Ready"
            or (S.dbIndexRunning and
                ("Building (" .. tostring(S.dbIndexProcessed or 0)
                .. "/" .. tostring(S.dbIndexTotal or 0) .. ")") or "Not started")
        indexStatus:SetText("Quest index: " .. indexText)
        local optionalStatus = TomTomStatus()
        tomTomStatus:SetText("TomTom (optional): " .. optionalStatus)
    end)
    panel:Hide()
    diagnosticsPanel = panel
    return panel
end

local function ToggleDiagnosticsPanel(parent)
    local panel = CreateDiagnosticsPanel(parent)
    if not panel then return end
    if panel:IsShown() then
        panel:Hide()
        Print("Advanced diagnostics closed.")
    else
        panel:Show()
        Print("Advanced diagnostics opened.")
    end
end

local function CreateOptionsPanel()
    if optionsPanel then return optionsPanel end
    if not UIParent or type(CreateFrame) ~= "function" then return nil end

    local panel = CreateFrame("Frame", "QITOptionsPanel", UIParent)
    panel:SetSize(360, 510)
    RestoreOptionsPanelPosition(panel)
    panel:SetFrameStrata("DIALOG")
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveOptionsPanelPosition(self)
    end)

    -- Restrained Warcraft-style frame: warm charcoal, aged-gold trim,
    -- and a quiet title band. Keep native WoW controls (checkboxes, reset,
    -- close) so other UI packs can still restyle their normal templates.
    local border = panel:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    SetSolidColor(border, 0.42, 0.33, 0.20, 0.98)
    local background = panel:CreateTexture(nil, "BORDER")
    background:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -2)
    background:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -2, 2)
    SetSolidColor(background, 0.055, 0.052, 0.047, 0.98)

    local headerBand = panel:CreateTexture(nil, "ARTWORK")
    headerBand:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    headerBand:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -3, -3)
    headerBand:SetHeight(43)
    SetSolidColor(headerBand, 0.125, 0.101, 0.072, 0.96)
    local RefreshTheme = NewThemeRefresh(panel, function(visible)
        for _, texture in ipairs({ border, background, headerBand }) do
            if visible then texture:Show() else texture:Hide() end
        end
    end)

    local stripe = panel:CreateTexture(nil, "ARTWORK")
    stripe:SetHeight(2)
    stripe:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -45)
    stripe:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -16, -45)
    SetSolidColor(stripe, 0.66, 0.48, 0.25, 0.94)

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -16)
    title:SetText("Quest Item Tracker Forever")
    if type(title.SetTextColor) == "function" then
        title:SetTextColor(1, 0.82, 0.41, 1)
    end
    local version = AddonVersion()
    if version then
        local versionLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        versionLabel:SetPoint("LEFT", title, "RIGHT", 8, -2)
        versionLabel:SetText("v" .. version)
        if type(versionLabel.SetTextColor) == "function" then
            versionLabel:SetTextColor(0.62, 0.58, 0.49, 1)
        end
    end
    local subTitle = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subTitle:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -58)
    subTitle:SetText("Changes save automatically")
    if type(subTitle.SetTextColor) == "function" then
        subTitle:SetTextColor(0.79, 0.75, 0.67, 1)
    end

    -- One light reports required QuestieDB readiness. Optional TomTom
    -- information stays in its hover, never as a second indicator.
    local statusLight = CreateFrame("Button", "QITQuestieDBStatus", panel)
    statusLight:SetSize(20, 20)
    statusLight:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -19, -52)
    statusLight:EnableMouse(true)
    local dot = statusLight:CreateTexture(nil, "ARTWORK")
    dot:SetSize(18, 18)
    dot:SetPoint("CENTER", statusLight, "CENTER", 0, 0)
    dot:SetTexture(QIT_STATUS_TEXTURE)
    statusLight.dot = dot
    questieDBStatusLight = statusLight
    statusLight:SetScript("OnEnter", function(self)
        if not GameTooltip or type(GameTooltip.SetOwner) ~= "function"
            or type(GameTooltip.SetText) ~= "function"
            or type(GameTooltip.AddLine) ~= "function" then return end
        local ready, title, explanation = QuestieDBStatus()
        local tomTomState, tomTomHelp, tomTomReady = TomTomStatus()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, ready and 0.28 or 1, ready and 0.9 or 0.3, ready and 0.4 or 0.3)
        GameTooltip:AddLine("QuestieDB (required): " .. (ready and "Ready" or "Needs attention"),
            ready and 0.45 or 1, ready and 0.92 or 0.45, ready and 0.55 or 0.4, true)
        if not ready then
            GameTooltip:AddLine(explanation, 0.85, 0.85, 0.85, true)
        end
        GameTooltip:AddLine("TomTom (optional): " .. tomTomState,
            tomTomReady and 0.52 or 0.74,
            tomTomReady and 0.86 or 0.74,
            tomTomReady and 0.85 or 0.74, true)
        GameTooltip:AddLine(tomTomHelp, 0.76, 0.76, 0.76, true)
        GameTooltip:AddLine("Click for advanced diagnostics.", 0.92, 0.77, 0.49, true)
        GameTooltip:Show()
    end)
    statusLight:SetScript("OnLeave", function(self)
        if GameTooltip and type(GameTooltip.GetOwner) == "function"
            and GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    statusLight:SetScript("OnClick", function(self)
        if GameTooltip and type(GameTooltip.GetOwner) == "function"
            and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
        ToggleDiagnosticsPanel(panel)
    end)
    UpdateQuestieDBStatusLight()

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() panel:Hide() end)

    -- Three matching bronze rules separate four equal settings sections.
    -- Five tiny color-texture strips form a gold diamond at each center.
    -- No new media or client-specific texture rotation is required.
    local function CreateSectionDivider(topInset)
        for _, startX in ipairs({25, 190}) do
            local rule = panel:CreateTexture(nil, "ARTWORK")
            rule:SetSize(145, 1)
            rule:SetPoint("TOPLEFT", panel, "TOPLEFT", startX, -topInset)
            SetSolidColor(rule, 0.42, 0.30, 0.17, 0.65)
        end
        for row, width in ipairs({2, 4, 6, 4, 2}) do
            local accent = panel:CreateTexture(nil, "ARTWORK")
            accent:SetSize(width, 1)
            accent:SetPoint("TOP", panel, "TOPLEFT", 180, -(topInset - 2 + row - 1))
            SetSolidColor(accent, 0.72, 0.51, 0.23, 0.94)
        end
    end
    CreateSectionDivider(138)
    CreateSectionDivider(221)
    CreateSectionDivider(312)

    local entries = {
        {
            key = "showIDs", label = "Show IDs", y = -103,
            help = "On stock WoW, show item and spell IDs on tooltips and "
                .. "quest IDs in QITF's quest lists. When another UI handles "
                .. "IDs, use that UI's settings instead.",
        },
        {
            key = "showQuestLevels", label = "Show quest levels", y = -181,
            help = "Show each quest's level next to its name.",
        },
        {
            key = "showTurnInDetails", label = "Show turn-in locations", y = -357,
            help = "Show known quest-finisher NPCs and zones from QuestieDB. No waypoints are created.",
        },
        {
            key = "showTurnInCoordinates", label = "Show coordinates", y = -395,
            help = "Include known coordinates with turn-in locations. Requires Show turn-in locations; off by default.",
        },
    }
    local headings = {
        { title = "IDENTIFIERS", y = -83 },
        { title = "TOOLTIP DISPLAY", y = -158 },
        { title = "INVENTORY DISPLAY", y = -241 },
        { title = "TURN-IN INFORMATION", y = -332 },
    }
    for _, heading in ipairs(headings) do
        local label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("TOPLEFT", panel, "TOPLEFT", 25, heading.y)
        label:SetText(heading.title)
        if type(label.SetTextColor) == "function" then
            label:SetTextColor(0.82, 0.65, 0.38, 1)
        end
    end
    -- Inventory Display is a full section with the same heading style and
    -- divider as every other group; the three buttons remain one preference.
    -- Native buttons avoid client-dependent dropdown APIs.

    local inventoryModes = {
        {key="all", label="Bags + Bank", x=23, width=115,
            help="Show carried and banked quantities. Closed-bank counts are cached and may be stale."},
        {key="bags", label="Bags only", x=145, width=86,
            help="Show carried quantities only. Bank snapshots continue updating invisibly."},
        {key="off", label="Hide counts", x=238, width=99,
            help="Hide the inventory summary. Quest Have/Need progress and item advice remain visible."},
    }
    local function RefreshInventoryControls()
        local selected = InventoryDisplayMode()
        for _, mode in ipairs(inventoryModes) do
            local control = mode.button
            if control then
                if selected == mode.key then
                    if type(control.LockHighlight) == "function" then control:LockHighlight() end
                else
                    if type(control.UnlockHighlight) == "function" then control:UnlockHighlight() end
                end
                -- The selected choice stays gold even when the client's
                -- button template does not support highlight locking.
                control:SetText(selected == mode.key
                    and ("|cffffd17b" .. mode.label .. "|r") or mode.label)
            end
        end
    end
    for _, mode in ipairs(inventoryModes) do
        local control = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        control:SetSize(mode.width, 24)
        control:SetPoint("TOPLEFT", panel, "TOPLEFT", mode.x, -266)
        control.inventoryDisplayMode = mode.key
        control:SetScript("OnClick", function()
            S.DB.settings.inventoryDisplay = mode.key
            S.DB.settings.showInventoryBreakdown = nil -- retire old checkbox
            RefreshInventoryControls()
        end)
        control:SetScript("OnEnter", function(self)
            if not GameTooltip or type(GameTooltip.SetOwner) ~= "function"
                or type(GameTooltip.SetText) ~= "function"
                or type(GameTooltip.AddLine) ~= "function" then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("Inventory display: " .. mode.label, 0.92, 0.77, 0.49)
            GameTooltip:AddLine(mode.help, 0.95, 0.95, 0.95, true)
            GameTooltip:Show()
        end)
        control:SetScript("OnLeave", function(self)
            if GameTooltip and type(GameTooltip.GetOwner) == "function"
                and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
        end)
        mode.button = control
    end
    RefreshInventoryControls()

    local checkboxes = {}
    local idControl
    local function RefreshIDControl()
        if not idControl then return end
        local control, label = idControl.frame, idControl.label
        local owner = ExternalIDOwner()
        if owner then
            -- We never change another UI's SavedVariables or tooltip lines.
            -- Save the player's QITF choice for when that UI is unloaded.
            control:SetChecked(false)
            if type(control.Disable) == "function" then control:Disable() end
            label:SetText("Show IDs  (Handled by UI)")
            if type(label.SetTextColor) == "function" then
                label:SetTextColor(0.57, 0.55, 0.51, 1)
            end
        else
            if type(control.Enable) == "function" then control:Enable() end
            control:SetChecked(SettingEnabled("showIDs"))
            label:SetText("Show IDs")
            if type(label.SetTextColor) == "function" then
                label:SetTextColor(1, 1, 1, 1)
            end
        end
    end
    for i, entry in ipairs(entries) do
        local checkbox = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        checkbox:SetSize(25, 25)
        checkbox:SetPoint("TOPLEFT", panel, "TOPLEFT", 22, entry.y)
        checkbox:SetChecked(SettingEnabled(entry.key))
        -- Expand the checkbox's mouse area across its text, so hovering
        -- anywhere on the option shows its help and clicking text works too.
        if type(checkbox.SetHitRectInsets) == "function" then
            checkbox:SetHitRectInsets(0, -255, 0, 0)
        end
        checkbox:SetScript("OnEnter", function(self)
            if not GameTooltip or type(GameTooltip.SetOwner) ~= "function"
                or type(GameTooltip.SetText) ~= "function"
                or type(GameTooltip.AddLine) ~= "function" then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(entry.label, 0.92, 0.77, 0.49)
            GameTooltip:AddLine(entry.help, 0.95, 0.95, 0.95, true)
            GameTooltip:Show()
        end)
        checkbox:SetScript("OnLeave", function(self)
            if GameTooltip and type(GameTooltip.GetOwner) == "function"
                and GameTooltip:GetOwner() == self then
                GameTooltip:Hide()
            end
        end)
        local label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("LEFT", checkbox, "RIGHT", 8, 0)
        label:SetText(entry.label)
        checkbox:SetScript("OnClick", function(self)
            if entry.key == "showIDs" and ExternalIDOwner() then
                RefreshIDControl()
                return
            end
            -- Forever's checkbox API may return 1/nil instead of true/false.
            -- Treat zero, nil and false as off; persist an actual boolean.
            local checked = self:GetChecked()
            S.DB.settings[entry.key] = checked ~= nil and checked ~= false and checked ~= 0
        end)
        checkboxes[#checkboxes + 1] = { frame = checkbox, key = entry.key }
        if entry.key == "showIDs" then
            idControl = { frame = checkbox, label = label }
        end
    end
    RefreshIDControl()

    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(125, 24)
    reset:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 18, 19)
    reset:SetText("Reset defaults")
    reset:SetScript("OnClick", function()
        for key, value in pairs(DEFAULT_SETTINGS) do S.DB.settings[key] = value end
        S.DB.settings.showInventoryBreakdown = nil
        S.DB.settings.optionsPanelPosition = nil
        RestoreOptionsPanelPosition(panel)
        for _, row in ipairs(checkboxes) do
            row.frame:SetChecked(SettingEnabled(row.key))
        end
        RefreshIDControl()
        RefreshInventoryControls()
    end)

    -- Keep reload beside Reset rather than routing through another UI's menu.
    -- A known EllesmereUI owner intentionally disables our duplicate control.
    -- The native /reload command remains available regardless of UI pack.
    local reload = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reload:SetSize(125, 24)
    reload:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -18, 19)
    reload:SetText("Reload UI")

    local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    -- Center the hint over its action instead of spanning the entire footer.
    hint:SetPoint("BOTTOM", reload, "TOP", 0, 12)
    if type(hint.SetTextColor) == "function" then
        hint:SetTextColor(0.63, 0.60, 0.54, 1)
    end

    local function RefreshReloadControl()
        local owner = ExternalReloadOwner()
        if owner then
            if type(reload.Disable) == "function" then reload:Disable() end
            hint:SetText("Reload via " .. owner)
        elseif type(ReloadUI) ~= "function" then
            if type(reload.Disable) == "function" then reload:Disable() end
            hint:SetText("Reload unavailable on this client")
        else
            if type(reload.Enable) == "function" then reload:Enable() end
            hint:SetText("")
        end
    end
    reload:SetScript("OnEnter", function(self)
        if not GameTooltip or type(GameTooltip.SetOwner) ~= "function"
            or type(GameTooltip.SetText) ~= "function"
            or type(GameTooltip.AddLine) ~= "function" then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local owner = ExternalReloadOwner()
        GameTooltip:SetText("Reload UI", 0.92, 0.77, 0.49)
        if owner then
            GameTooltip:AddLine("Use " .. owner .. " to reload, or type /reload.",
                0.85, 0.85, 0.85, true)
        else
            GameTooltip:AddLine("Reload the game's interface. This doesn't reset your QITF settings.",
                0.95, 0.95, 0.95, true)
        end
        GameTooltip:Show()
    end)
    reload:SetScript("OnLeave", function(self)
        if GameTooltip and type(GameTooltip.GetOwner) == "function"
            and GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    reload:SetScript("OnClick", function()
        -- Recheck at click time as a UI can initialize after this panel.
        if ExternalReloadOwner() then RefreshReloadControl(); return end
        if type(ReloadUI) == "function" then ReloadUI() end
    end)
    RefreshReloadControl()

    panel:SetScript("OnShow", function()
        RefreshTheme()
        UpdateQuestieDBStatusLight()
        for _, row in ipairs(checkboxes) do
            row.frame:SetChecked(SettingEnabled(row.key))
        end
        RefreshIDControl()
        RefreshReloadControl()
        RefreshInventoryControls()
    end)
    panel:SetScript("OnHide", function()
        if diagnosticsPanel then diagnosticsPanel:Hide() end
    end)
    panel:Hide()
    optionsPanel = panel
    return panel
end

local function ToggleOptionsPanel()
    local panel = CreateOptionsPanel()
    if not panel then
        Print("Settings UI is unavailable. The minimap may not be initialized yet.")
        return
    end
    if panel:IsShown() then panel:Hide() else panel:Show() end
end

api.UpdateQuestieDBStatusLight = UpdateQuestieDBStatusLight
api.ToggleOptionsPanel = ToggleOptionsPanel
