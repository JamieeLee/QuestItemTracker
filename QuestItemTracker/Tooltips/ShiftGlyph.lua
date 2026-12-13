-- QITF / Tooltips/ShiftGlyph.lua: compact inline Shift-key hint for grouped faction turn-ins.
local _, NS = ...
assert(type(NS) == "table", "QIT requires WoW's addon namespace")
local api = assert(NS.api)
local SafeCall = assert(api.SafeCall, "QIT load order: SafeCall")

local FONT_PATH = "Interface\\AddOns\\QuestItemTracker\\Media\\QITF-Shift.ttf"
local SHIFT_GLYPH = string.char(226, 135, 167) -- U+21E7: ⇧
local HINT_GAP = 3
local MIN_TOOLTIP_WIDTH = 380
local hintsByTooltip = setmetatable({}, { __mode = "k" })
local usedByTooltip = setmetatable({}, { __mode = "k" })

local function IsEligible(grouped, count)
    count = tonumber(count)
    return grouped == "faction" and count ~= nil and count >= 5
end

local function ClearHints(tooltip)
    local hints = tooltip and hintsByTooltip[tooltip]
    if not hints then return end
    for _, hint in pairs(hints) do
        if hint then SafeCall(hint.Hide, hint) end
    end
    usedByTooltip[tooltip] = 0
end

local function NewFontString(tooltip)
    if type(tooltip.CreateFontString) ~= "function" then return nil end
    local ok, fontString = pcall(tooltip.CreateFontString, tooltip, nil, "OVERLAY")
    if ok then return fontString end
    return nil
end

-- Overlay FontStrings do not contribute to GameTooltip's auto-sized width.
-- Give this grouped row a predictable minimum width, then place the cue directly
-- after its measured text instead of silently hiding it when the original box is narrow.
local function EnsureHintWidth(tooltip)
    SafeCall(tooltip.SetMinimumWidth, tooltip, MIN_TOOLTIP_WIDTH)
end

local function ShowHint(tooltip, lineIndex)
    if not tooltip or type(lineIndex) ~= "number" or lineIndex < 1 then return false end
    local name = SafeCall(tooltip.GetName, tooltip)
    if type(name) ~= "string" or name == "" or type(_G) ~= "table" then return false end
    local sourceLine = _G[name .. "TextLeft" .. tostring(lineIndex)]
    if not sourceLine then return false end

    local textWidth = tonumber(SafeCall(sourceLine.GetStringWidth, sourceLine))
    if not textWidth then return false end
    local nativeFont, nativeSize, nativeFlags = SafeCall(sourceLine.GetFont, sourceLine)
    nativeSize = tonumber(nativeSize) or 12

    local hints = hintsByTooltip[tooltip]
    if not hints then
        hints = {}
        hintsByTooltip[tooltip] = hints
    end
    local index = (usedByTooltip[tooltip] or 0) + 1
    local hint = hints[index]
    if not hint then
        hint = NewFontString(tooltip)
        if not hint then return false end
        hints[index] = hint
    end

    local ok = pcall(hint.SetFont, hint, FONT_PATH, math.max(9, nativeSize - 1), "THICKOUTLINE")
    if not ok then
        SafeCall(hint.Hide, hint)
        return false
    end
    SafeCall(hint.SetText, hint, SHIFT_GLYPH)
    SafeCall(hint.SetTextColor, hint, 0.58, 0.66, 0.74, 1)
    EnsureHintWidth(tooltip)

    SafeCall(hint.ClearAllPoints, hint)
    SafeCall(hint.SetPoint, hint, "LEFT", sourceLine, "LEFT", textWidth + HINT_GAP, 0)
    SafeCall(hint.Show, hint)
    usedByTooltip[tooltip] = index
    return true
end

api.IsShiftPinHintEligible = IsEligible
api.ClearShiftPinHints = ClearHints
api.ShowShiftPinHint = ShowHint
