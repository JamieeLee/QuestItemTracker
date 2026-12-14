local NS = { api = {} }
local parent = { GetFrameLevel = function() return 500 end }
local created, built, painted, stock = 0, 0, 0, true
function CreateFrame(kind, name, owner)
    assert(kind == 'Frame' and owner == parent)
    created = created + 1
    local f = {}
    function f:SetAllPoints(p) assert(p == parent) end
    function f:EnableMouse(on) assert(on == false) end
    function f:SetFrameLevel(level) assert(level == 499) end
    function f:Show() self.visible = true end
    function f:Hide() self.visible = false end
    return f
end
local skin
local function setStock(on) stock = on end
assert(loadfile('QuestItemTracker/UI/Theme.lua'))('QuestItemTracker', NS)
local refresh = NS.api.NewThemeRefresh(parent, setStock)
refresh()
assert(stock and created == 0, 'stock fallback must not allocate a skin')
EllesmereUI = { MakeTooltipLook = function(f) built = built + 1; skin = f end,
    PaintTooltipLook = function(f) assert(f == skin and f.visible); painted = painted + 1 end }
refresh()
assert(not stock and created == 1 and built == 1 and painted == 1 and skin.visible)
refresh()
assert(not stock and created == 1 and built == 1 and painted == 2, 'repaint, do not recreate')
EUI_CLIENT_BLOCKED = true
refresh()
assert(stock and not skin.visible)
EUI_CLIENT_BLOCKED = nil
refresh()
assert(not stock and skin.visible and created == 1)
EllesmereUI.PaintTooltipLook = function() error('incompatible theme') end
refresh()
assert(stock and not skin.visible)
refresh()
assert(stock and created == 1)
EllesmereUI.MakeTooltipLook = function(f) skin = f; error('partial initialization') end
local other = NS.api.NewThemeRefresh(parent, setStock)
other()
assert(stock and not skin.visible and created == 2)
other()
assert(created == 2, 'failed provider must not allocate again')
print('PASS: stock, optional provider, repaint, blocked provider, and partial failure fallback')
