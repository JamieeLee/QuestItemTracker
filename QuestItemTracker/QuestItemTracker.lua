-- QITF / QuestItemTracker.lua: owns questitemtracker.lua responsibilities.
local addonName, NS = ...
assert(type(NS) == "table", "QIT requires WoW's addon namespace")
local S = assert(NS.state, "QIT Core/History.lua must load first")
local api = assert(NS.api)
local AttachSavedVariables = assert(api.AttachSavedVariables, "QIT load order: AttachSavedVariables")
local SafeCall = assert(api.SafeCall, "QIT load order: SafeCall")
local InitializeCharacterData = assert(api.InitializeCharacterData, "QIT load order: InitializeCharacterData")
local SyncQuestHistory = assert(api.SyncQuestHistory, "QIT load order: SyncQuestHistory")
local QuestieDBReady = assert(api.QuestieDBReady, "QIT load order: QuestieDBReady")
local BuildQuestItemIndex = assert(api.BuildQuestItemIndex, "QIT load order: BuildQuestItemIndex")
local UpdateQuestieDBStatusLight = assert(api.UpdateQuestieDBStatusLight, "QIT load order: UpdateQuestieDBStatusLight")
local CreateMinimapButton = assert(api.CreateMinimapButton, "QIT load order: CreateMinimapButton")
local StartPinController = assert(api.StartPinController, "QIT load order: StartPinController")
local InstallTooltipHook = assert(api.InstallTooltipHook, "QIT load order: InstallTooltipHook")
local HandleQuestAccepted = assert(api.HandleQuestAccepted, "QIT load order: HandleQuestAccepted")
local HandleQuestTurnedIn = assert(api.HandleQuestTurnedIn, "QIT load order: HandleQuestTurnedIn")
local HandleQuestRemoved = assert(api.HandleQuestRemoved, "QIT load order: HandleQuestRemoved")
local RestoreBankSnapshot = assert(api.RestoreBankSnapshot, "QIT load order: RestoreBankSnapshot")
local ScanOpenBank = assert(api.ScanOpenBank, "QIT load order: ScanOpenBank")
local IsBankOpen = assert(api.IsBankOpen, "QIT load order: IsBankOpen")
local InvalidateBankLiveSnapshot = assert(api.InvalidateBankLiveSnapshot, "QIT load order: InvalidateBankLiveSnapshot")
local MarkBankSnapshotDirty = assert(api.MarkBankSnapshotDirty, "QIT load order: MarkBankSnapshotDirty")

-- Bank slot events can fire in bursts while the client is updating inventory.
-- Coalesce them and only save a snapshot when the bank is actually visible.
local bankScanQueued = false
local bankErrorReported = false
-- Bank caching is optional. A cache error must not block the addon UI or
-- tooltip registration. Report the first unexpected error for bug reports.
local function ProtectedBankCall(fn)
    local ok, err = pcall(fn)
    if not ok and not bankErrorReported then
        bankErrorReported = true
        if DEFAULT_CHAT_FRAME and type(DEFAULT_CHAT_FRAME.AddMessage) == "function" then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffb347QIT:|r Bank cache error: " .. tostring(err))
        end
    end
end
local function QueueBankScan(bankOpening)
    if not bankOpening and not IsBankOpen() then return end
    -- Opening a fresh bank must never reuse a previous session's live flag.
    if bankOpening then InvalidateBankLiveSnapshot() end
    MarkBankSnapshotDirty()
    if bankScanQueued then return end
    bankScanQueued = true
    if C_Timer and type(C_Timer.After) == "function" then
        local ok = pcall(C_Timer.After, 0.15, function()
            bankScanQueued = false
            if IsBankOpen() then ProtectedBankCall(ScanOpenBank) end
        end)
        if ok then return end
    end
    bankScanQueued = false
    if IsBankOpen() then ProtectedBankCall(ScanOpenBank) end
end

-- A broken optional subsystem must not hide the minimap button on login.
-- Character initialization is required: do not proceed with unscoped history.
local function ProtectedStartupCall(label, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok and DEFAULT_CHAT_FRAME and type(DEFAULT_CHAT_FRAME.AddMessage) == "function" then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffb347QIT:|r " .. tostring(label) .. ": " .. tostring(err))
    end
    return ok
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("QUEST_ACCEPTED")
frame:RegisterEvent("QUEST_TURNED_IN")
frame:RegisterEvent("QUEST_REMOVED")
frame:RegisterEvent("QUEST_LOG_UPDATE")
-- Forever variants may expose different bank/inventory events. An unknown
-- event must never prevent the entire addon from initializing (including the
-- minimap button and QuestieDB status). Bank scans also happen from tooltips.
local function TryRegisterBankEvent(event)
    pcall(frame.RegisterEvent, frame, event)
end
TryRegisterBankEvent("BANKFRAME_OPENED")
TryRegisterBankEvent("BANKFRAME_CLOSED")
TryRegisterBankEvent("PLAYERBANKSLOTS_CHANGED")
TryRegisterBankEvent("PLAYERBANKBAGSLOTS_CHANGED")
TryRegisterBankEvent("BAG_UPDATE")
TryRegisterBankEvent("BAG_UPDATE_DELAYED")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        if not ProtectedStartupCall("Character initialization", InitializeCharacterData) then return end
        ProtectedBankCall(RestoreBankSnapshot)
        -- The visible UI comes first: failures in history/indexing cannot
        -- regress to a mysteriously missing minimap button.
        ProtectedStartupCall("Minimap initialization", CreateMinimapButton)
        ProtectedStartupCall("Tooltip initialization", InstallTooltipHook)
        ProtectedStartupCall("Shift-pin initialization", StartPinController)
        ProtectedStartupCall("Quest history sync", SyncQuestHistory, true)
        if QuestieDBReady() then
            ProtectedStartupCall("QuestieDB index startup", BuildQuestItemIndex)
        end
        -- No user setup/import command is required. The current quest log and
        -- all completed quest IDs are synchronized automatically at login.
    elseif event == "ADDON_LOADED" then
        local addonName = ...
        if addonName == "QuestItemTracker" then
            -- The definitive SavedVariables table exists at this point,
            -- including on clients without LoadSavedVariablesFirst support.
            ProtectedStartupCall("SavedVariables initialization", AttachSavedVariables)
        elseif addonName == "QuestieDB" then
            ProtectedStartupCall("Dependency status", UpdateQuestieDBStatusLight)
            ProtectedStartupCall("Tooltip initialization", InstallTooltipHook)
            if S.CHARACTER_DATA then
                ProtectedStartupCall("Quest history sync", SyncQuestHistory, true)
            end
            ProtectedStartupCall("QuestieDB index startup", BuildQuestItemIndex)
        end
    elseif event == "BANKFRAME_OPENED" then
        -- BANKFRAME_OPENED may fire before the window is shown; defer once.
        QueueBankScan(true)
    elseif event == "BANKFRAME_CLOSED" then
        -- Preserve the last verified snapshot; closed slots are unavailable.
        bankScanQueued = false
        InvalidateBankLiveSnapshot()
    elseif event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERBANKBAGSLOTS_CHANGED"
        or event == "BAG_UPDATE" or event == "BAG_UPDATE_DELAYED" then
        QueueBankScan()
    elseif event == "QUEST_ACCEPTED" then
        S.completedQuestSnapshot = nil
        HandleQuestAccepted(...)
        SyncQuestHistory(false)
    elseif event == "QUEST_TURNED_IN" then
        S.completedQuestSnapshot = nil
        HandleQuestTurnedIn(...)
        SyncQuestHistory(true)
    elseif event == "QUEST_REMOVED" then
        S.completedQuestSnapshot = nil
        HandleQuestRemoved(...)
        SyncQuestHistory(true)
    elseif event == "QUEST_LOG_UPDATE" then
        S.completedQuestSnapshot = nil
        SyncQuestHistory(false)
    end
end)

