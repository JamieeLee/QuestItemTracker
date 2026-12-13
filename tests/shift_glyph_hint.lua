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
_G.GameTooltipTextLeft7 = sourceLine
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
assert(#tooltip.created == 2, "one glyph and one native-text label should be created")
local glyph, pin = tooltip.created[1], tooltip.created[2]
assert(glyph.font == "Interface\\AddOns\\QuestItemTracker\\Media\\QITF-Shift.ttf",
    "Shift glyph must use the bundled subset font")
assert(glyph.text == string.char(226, 135, 167), "glyph must be U+21E7")
assert(pin.text == "Pin" and pin.font == "Fonts\\FRIZQT__.TTF",
    "Pin label must retain the game's native tooltip font")
assert(glyph.points[1][1] == "LEFT" and glyph.points[1][2] == sourceLine
    and glyph.points[1][4] == 187, "glyph must sit inline after the quest row")
assert(pin.points[1][1] == "LEFT" and pin.points[1][2] == glyph,
    "Pin label must sit immediately after the glyph")
assert(glyph.shown and pin.shown, "both hint elements must be visible")

assert(api.ShowShiftPinHint(tooltip, 7), "repeated render should reuse existing font strings")
assert(#tooltip.created == 2, "repeated renders must not leak font strings")
api.ClearShiftPinHints(tooltip)
assert(not glyph.shown and not pin.shown, "clearing a tooltip must hide the hint")
assert(api.ShowShiftPinHint(tooltip, 7), "hint must render again after clearing")
assert(#tooltip.created == 2 and glyph.shown and pin.shown,
    "cleared font strings must be safely reused")
_G.GameTooltipTextLeft7 = nil
print("PASS: Shift glyph hint uses the subset font, stays inline, respects the 5-quest faction threshold, and reuses tooltip font strings")
