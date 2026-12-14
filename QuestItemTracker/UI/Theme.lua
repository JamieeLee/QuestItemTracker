-- Optional appearance-only integration for QITF-owned panels.
local _, NS = ...
local api = assert(NS.api)

-- Keep the provider on a decorative child, never on the interactive panel.
-- This isolates partial skin failures and preserves our layout and mouse handling.
local function NewThemeRefresh(frame, showStock)
    local chrome, initialized, failed
    local stockVisible = true
    local function Stock(visible)
        if stockVisible == visible then return end
        showStock(visible)
        stockVisible = visible
    end
    return function()
        local ui = _G and _G.EllesmereUI
        if not (_G and _G.EUI_CLIENT_BLOCKED) and type(ui) == "table"
            and type(ui.MakeTooltipLook) == "function"
            and type(ui.PaintTooltipLook) == "function" and not failed then
            local ok = pcall(function()
                if not chrome then
                    chrome = CreateFrame("Frame", nil, frame)
                    chrome:SetAllPoints(frame)
                    chrome:EnableMouse(false)
                end
                chrome:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
                if not initialized then
                    assert(ui.MakeTooltipLook(chrome) ~= false)
                    initialized = true
                end
                chrome:Show()
                assert(ui.PaintTooltipLook(chrome) ~= false)
            end)
            if ok then Stock(false); return end
            -- An incompatible provider must not leave partial art visible or
            -- cause repeated allocations/errors on every subsequent hover.
            failed = true
        end
        if chrome then chrome:Hide() end
        Stock(true)
    end
end

api.NewThemeRefresh = NewThemeRefresh
