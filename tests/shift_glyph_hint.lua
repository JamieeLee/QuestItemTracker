-- Verify the native right-column Shift glyph, threshold, and tooltip cleanup.
local api = {
    SafeCall = function(fn, ...)
        if type(fn) ~= "function" then return nil end
        local ok, a, b, c = pcall(fn, ...)
        if ok then return a, b, c end
        return nil
    end,
}
local NS = { api = api }
local addonName = "QuestItemTracker"
local FONT_PATH = "Interface\\AddOns\\QuestItemTracker\\Media\\QITF-Shift.ttf"
local SHIFT_GLYPH = string.char(226, 135, 167)

local function NewRightFontString()
    local fs = {
        font = "Fonts\\FRIZQT__.TTF",
        size = 12,
        flags = "",
        text = "",
        color = nil,
    }
    function fs:GetFont() return self.font, self.size, self.flags end
    function fs:SetFont(path, size, flags)
        self.font, self.size, self.flags = path, size, flags
    end
    function fs:SetText(value) self.text = value end
    function fs:SetTextColor(r, g, b, a) self.color = { r, g, b, a } end
    return fs
end

_G.GameTooltipTextRight7 = NewRightFontString()
_G.GameTooltipTextRight8 = NewRightFontString()
local tooltip = {}
function tooltip:GetName() return "GameTooltip" end

assert(loadfile("QuestItemTracker/Tooltips/ShiftGlyph.lua"))(addonName, NS)
assert(api.IsShiftPinHintEligible("faction", 4) == false, "four grouped quests must not get the hint")
assert(api.IsShiftPinHintEligible("faction", 5) == true, "five grouped faction quests must get the hint")
assert(api.IsShiftPinHintEligible("ordinary", 5) == false, "ordinary quest rows must not get the hint")
assert(api.IsShiftPinHintEligible("repeatable", 9) == false, "repeatable rows must not get the hint")

local right7 = _G.GameTooltipTextRight7
assert(api.ShowShiftPinHint(tooltip, 7), "hint should style an AddDoubleLine right column")
assert(right7.font == FONT_PATH and right7.size == 13 and right7.flags == "OUTLINE",
    "Shift glyph must use the bundled subset font")
assert(right7.text == SHIFT_GLYPH, "right column must display only U+21E7")
assert(right7.color[1] == 0.58 and right7.color[4] == 1,
    "Shift glyph must retain the subdued hint color")

local right8 = _G.GameTooltipTextRight8
assert(api.ShowShiftPinHint(tooltip, 8), "a second eligible row should get its own right-column glyph")
assert(right8.font == FONT_PATH and right8.text == SHIFT_GLYPH,
    "each eligible row must style its own native right column")

api.ClearShiftPinHints(tooltip)
assert(right7.font == "Fonts\\FRIZQT__.TTF" and right7.size == 12 and right7.flags == "",
    "clearing must restore the game's original font on recycled tooltip lines")
assert(right7.text == "" and right8.text == "",
    "clearing must remove stale Shift glyph text from recycled right columns")
assert(api.ShowShiftPinHint(tooltip, 7), "the glyph must render again after clearing")
assert(right7.font == FONT_PATH and right7.text == SHIFT_GLYPH,
    "the native right column must be safely reusable after cleanup")

api.ClearShiftPinHints(tooltip)
_G.GameTooltipTextRight7 = nil
_G.GameTooltipTextRight8 = nil
print("PASS: Shift glyph uses the native right column, respects the 5-quest faction threshold, and restores recycled tooltip fonts")
