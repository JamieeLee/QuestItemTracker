-- QITF / Tooltips/ShiftGlyph.lua: styles the native right-column Shift cue.
local _, NS = ...
assert(type(NS) == "table", "QIT requires WoW's addon namespace")
local api = assert(NS.api)
local SafeCall = assert(api.SafeCall, "QIT load order: SafeCall")

local FONT_PATH = "Interface\\AddOns\\QuestItemTracker\\Media\\QITF-Shift.ttf"
local SHIFT_GLYPH = string.char(226, 135, 167) -- U+21E7: ⇧
local hintsByTooltip = setmetatable({}, { __mode = "k" })

local function IsEligible(grouped, count)
    count = tonumber(count)
    return grouped == "faction" and count ~= nil and count >= 5
end

local function ClearHints(tooltip)
    local hints = tooltip and hintsByTooltip[tooltip]
    if not hints then return end

    -- AddDoubleLine owns this FontString. Restore its game font before the
    -- tooltip recycles the right column for another line or another item.
    for _, hint in pairs(hints) do
        local fontString = hint.fontString
        if fontString then
            SafeCall(fontString.SetFont, fontString,
                hint.nativeFont, hint.nativeSize, hint.nativeFlags)
            SafeCall(fontString.SetText, fontString, "")
        end
    end
    hintsByTooltip[tooltip] = nil
end

local function ShowHint(tooltip, lineIndex)
    if not tooltip or type(lineIndex) ~= "number" or lineIndex < 1 then return false end
    local name = SafeCall(tooltip.GetName, tooltip)
    if type(name) ~= "string" or name == "" or type(_G) ~= "table" then return false end

    -- The row is added with AddDoubleLine, so its right-hand FontString is
    -- measured and inset by WoW exactly like the item ID values above.
    local fontString = _G[name .. "TextRight" .. tostring(lineIndex)]
    if not fontString or type(fontString.SetFont) ~= "function"
        or type(fontString.SetText) ~= "function" then
        return false
    end

    local hints = hintsByTooltip[tooltip]
    if not hints then
        hints = {}
        hintsByTooltip[tooltip] = hints
    end

    local hint = hints[lineIndex]
    if not hint then
        local nativeFont, nativeSize, nativeFlags = SafeCall(fontString.GetFont, fontString)
        if not nativeFont then return false end
        hint = {
            fontString = fontString,
            nativeFont = nativeFont,
            nativeSize = tonumber(nativeSize) or 12,
            nativeFlags = nativeFlags,
        }
        hints[lineIndex] = hint
    end

    local ok = pcall(fontString.SetFont, fontString, FONT_PATH, hint.nativeSize + 1, "OUTLINE")
    if not ok then return false end
    SafeCall(fontString.SetText, fontString, SHIFT_GLYPH)
    SafeCall(fontString.SetTextColor, fontString, 0.58, 0.66, 0.74, 1)
    return true
end

api.IsShiftPinHintEligible = IsEligible
api.ClearShiftPinHints = ClearHints
api.ShowShiftPinHint = ShowHint
