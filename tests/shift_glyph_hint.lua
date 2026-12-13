-- Verify the compact Shift-key hint's glyph font, inline placement, threshold, and reuse.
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

local function NewFontString()
    local fs = { shown = false, points = {} }
    function fs:SetFont(path, size, flags) self.font = path; self.size = size; self.flags = flags end
    function fs:SetFontObject(object) self.fontObject = object end
    function fs:SetText(value) self.text = value end
    function fs:SetTextColor(r, g, b, a) self.color = { r, g, b, a } end
    function fs:ClearAllPoints() self.points = {} end
    function fs:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function fs:Show() self.shown = true end
    function fs:Hide() self.shown = false end
    return fs
end

local sourceLine = {
    GetStringWidth = function() return 184 end,
    GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
}
local secondSourceLine = {
    GetStringWidth = function() return 200 end,
    GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
}
_G.GameTooltipTextLeft7 = sourceLine
_G.GameTooltipTextLeft8 = secondSourceLine
local tooltip = { created = {} }
function tooltip:GetName() return "GameTooltip" end
function tooltip:CreateFontString()
    local fs = NewFontString()
    self.created[#self.created + 1] = fs
    return fs
end

assert(loadfile("QuestItemTracker/Tooltips/ShiftGlyph.lua"))(addonName, NS)
assert(api.IsShiftPinHintEligible("faction", 4) == false, "four grouped quests must not get the hint")
assert(api.IsShiftPinHintEligible("faction", 5) == true, "five grouped faction quests must get the hint")
assert(api.IsShiftPinHintEligible("ordinary", 5) == false, "ordinary quest rows must not get the hint")
assert(api.IsShiftPinHintEligible("repeatable", 9) == false, "repeatable rows must not get the hint")

assert(api.ShowShiftPinHint(tooltip, 7), "hint should render when the native row is available")
assert(#tooltip.created == 2, "one glyph and one native-text label should be created per eligible row")
local glyph, pin = tooltip.created[1], tooltip.created[2]
assert(glyph.font == "Interface\\AddOns\\QuestItemTracker\\Media\\QITF-Shift.ttf",
    "Shift glyph must use the bundled subset font")
assert(glyph.text == string.char(226, 135, 167), "glyph must be U+21E7")
assert(pin.text == "Pin" and pin.font == "Fonts\\FRIZQT__.TTF" and pin.size == 10,
    "Pin label must retain the native tooltip font at a compact size")
assert(glyph.points[1][1] == "LEFT" and glyph.points[1][2] == sourceLine
    and glyph.points[1][4] == 187, "glyph must sit inline after the quest row")
assert(pin.points[1][1] == "LEFT" and pin.points[1][2] == glyph,
    "Pin label must sit immediately after the glyph")
assert(glyph.shown and pin.shown, "both hint elements must be visible")

assert(api.ShowShiftPinHint(tooltip, 8), "a second eligible faction row should get its own hint")
assert(#tooltip.created == 4, "each eligible row needs its own pair of inline font strings")
local glyph2, pin2 = tooltip.created[3], tooltip.created[4]
assert(glyph2.points[1][2] == secondSourceLine and glyph2.points[1][4] == 203,
    "second glyph must anchor to its own quest row")

api.ClearShiftPinHints(tooltip)
assert(not glyph.shown and not pin.shown and not glyph2.shown and not pin2.shown,
    "clearing a tooltip must hide every hint")
assert(api.ShowShiftPinHint(tooltip, 7), "hint must render again after clearing")
assert(#tooltip.created == 4 and glyph.shown and pin.shown,
    "cleared font strings must be safely reused without creating more")
_G.GameTooltipTextLeft7 = nil
_G.GameTooltipTextLeft8 = nil
print("PASS: Shift glyph hint uses the subset font, stays inline, respects the 5-quest faction threshold, and reuses tooltip font strings")
