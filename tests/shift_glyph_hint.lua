-- Verify the Shift glyph sits close to the quest text and never crosses the tooltip edge.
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

local function NewFontString()
    local fs = { shown = false, points = {} }
    function fs:SetFont(path, size, flags)
        self.font, self.size, self.flags = path, size, flags
    end
    function fs:SetText(value) self.text = value end
    function fs:SetTextColor(r, g, b, a) self.color = { r, g, b, a } end
    function fs:GetStringWidth() return 7 end
    function fs:ClearAllPoints() self.points = {} end
    function fs:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function fs:Show() self.shown = true end
    function fs:Hide() self.shown = false end
    return fs
end

local sourceLine = {
    GetStringWidth = function() return 184 end,
    GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
    GetLeft = function() return 100 end,
}
local secondSourceLine = {
    GetStringWidth = function() return 184 end,
    GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
    GetLeft = function() return 200 end,
}
local edgeSourceLine = {
    GetStringWidth = function() return 184 end,
    GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
    GetLeft = function() return 400 end,
}
_G.GameTooltipTextLeft7 = sourceLine
_G.GameTooltipTextLeft8 = secondSourceLine
_G.GameTooltipTextLeft9 = edgeSourceLine

local tooltip = { created = {}, right = 296 }
function tooltip:GetName() return "GameTooltip" end
function tooltip:GetRight() return self.right end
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

assert(api.ShowShiftPinHint(tooltip, 7), "hint should render with the compact 4px right inset")
assert(#tooltip.created == 1, "one eligible row should create one overlay glyph")
local glyph = tooltip.created[1]
assert(glyph.font == FONT_PATH and glyph.size == 11 and glyph.flags == "OUTLINE",
    "Shift glyph must use the bundled subset font one point smaller than the row")
assert(glyph.text == SHIFT_GLYPH and glyph.shown,
    "the visible cue must contain only U+21E7")
assert(glyph.points[1][1] == "LEFT" and glyph.points[1][2] == sourceLine
    and glyph.points[1][4] == 185,
    "glyph must sit one pixel after the measured quest text")

-- The available space is exactly enough for the compact gap, glyph, and inset.
tooltip.right = 396
assert(api.ShowShiftPinHint(tooltip, 8), "a second eligible row should fit beside its text")
local glyph2 = tooltip.created[2]
assert(glyph2.points[1][2] == secondSourceLine and glyph2.points[1][4] == 185,
    "second glyph must remain close to its own quest text")
assert(glyph2.shown, "second glyph should be visible")

-- A row that cannot preserve the inset is not allowed to draw outside the box.
tooltip.right = 594
assert(not api.ShowShiftPinHint(tooltip, 9),
    "a glyph that cannot preserve the right inset must not be shown")
local glyph3 = tooltip.created[3]
assert(not glyph3.shown and #glyph3.points == 0,
    "an overhanging glyph must remain hidden")

api.ClearShiftPinHints(tooltip)
assert(not glyph.shown and not glyph2.shown and not glyph3.shown,
    "clearing a tooltip must hide every glyph")
assert(api.ShowShiftPinHint(tooltip, 7), "hint must render again after clearing")
assert(#tooltip.created == 3 and glyph.shown,
    "cleared glyph font strings must be safely reused without creating more")

_G.GameTooltipTextLeft7 = nil
_G.GameTooltipTextLeft8 = nil
_G.GameTooltipTextLeft9 = nil
print("PASS: Shift glyph stays one pixel after quest text, preserves a four-pixel inset, respects the 5-quest threshold, and never overhangs")
