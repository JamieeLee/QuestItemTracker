-- QITF / Tooltips/ShiftGlyph.lua: compact modifier-key hint for grouped faction turn-ins.
local _, NS = ...
assert(type(NS) == "table", "QIT requires WoW's addon namespace")
local api = assert(NS.api)
local SafeCall = assert(api.SafeCall, "QIT load order: SafeCall")

local FONT_PATH = "Interface\\AddOns\\QuestItemTracker\\Media\\QITF-Shift.ttf"
local SHIFT_GLYPH = string.char(226, 135, 167) -- U+21E7: ⇧
local hintsByTooltip = setmetatable({}, { __mode = "k" })
local usedByTooltip = setmetatable({}, { __mode = "k" })

local function IsEligible(grouped, count)
    count = tonumber(count)
    return grouped == "faction" and count ~= nil and count >= 5
end

local function ClearHints(tooltip)
    local hints = tooltip and hintsByTooltip[tooltip]
    if not hints then return end
    for _, hint in ipairs(hints) do
        if hint.glyph then SafeCall(hint.glyph.Hide, hint.glyph) end
        if hint.label then SafeCall(hint.label.Hide, hint.label) end
    end
    usedByTooltip[tooltip] = 0
end

local function NewFontString(tooltip)
    if type(tooltip.CreateFontString) ~= "function" then return nil end
    local ok, fontString = pcall(tooltip.CreateFontString, tooltip, nil, "OVERLAY")
    if ok then return fontString end
    return nil
end

local function ShowHint(tooltip, lineIndex)
    if not tooltip or type(lineIndex) ~= "number" or lineIndex < 1 then return false end
    local name = SafeCall(tooltip.GetName, tooltip)
    if type(name) ~= "string" or name == "" or type(_G) ~= "table" then return false end
    local sourceLine = _G[name .. "TextLeft" .. tostring(lineIndex)]
    if not sourceLine then return false end

    local width = tonumber(SafeCall(sourceLine.GetStringWidth, sourceLine))
    if not width then return false end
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
        local glyph = NewFontString(tooltip)
        local label = NewFontString(tooltip)
        if not glyph or not label then
            if glyph then SafeCall(glyph.Hide, glyph) end
            if label then SafeCall(label.Hide, label) end
            return false
        end
        hint = { glyph = glyph, label = label }
        hints[index] = hint
    end

    local okGlyph = pcall(hint.glyph.SetFont, hint.glyph, FONT_PATH, nativeSize + 1, "OUTLINE")
    if not okGlyph then
        SafeCall(hint.glyph.Hide, hint.glyph)
        SafeCall(hint.label.Hide, hint.label)
        return false
    end
    if nativeFont and type(hint.label.SetFont) == "function" then
        -- Keep the inline cue compact enough to fit the tooltip's existing
        -- measured row width; overlay FontStrings do not affect auto-sizing.
        pcall(hint.label.SetFont, hint.label, nativeFont, math.max(8, nativeSize - 2), nativeFlags)
    elseif GameTooltipText ~= nil and type(hint.label.SetFontObject) == "function" then
        pcall(hint.label.SetFontObject, hint.label, GameTooltipText)
    end

    hint.glyph:SetText(SHIFT_GLYPH)
    hint.glyph:SetTextColor(0.58, 0.66, 0.74, 1)
    hint.glyph:ClearAllPoints()
    hint.glyph:SetPoint("LEFT", sourceLine, "LEFT", width + 3, 0)

    hint.label:SetText("Pin")
    hint.label:SetTextColor(0.58, 0.66, 0.74, 1)
    hint.label:ClearAllPoints()
    hint.label:SetPoint("LEFT", hint.glyph, "RIGHT", 2, 0)

    hint.glyph:Show()
    hint.label:Show()
    usedByTooltip[tooltip] = index
    return true
end

api.IsShiftPinHintEligible = IsEligible
api.ClearShiftPinHints = ClearHints
api.ShowShiftPinHint = ShowHint
