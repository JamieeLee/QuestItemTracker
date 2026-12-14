-- Regression: partially successful tooltip installation must not stack auxiliary hooks.
local counts, attempts = {}, {}
local allowItems, allowHide = false, false
GameTooltip = {}
function GameTooltip:HookScript(name, callback)
    attempts[name] = (attempts[name] or 0) + 1
    if (name == "OnTooltipSetItem" or name == "OnShow") and not allowItems then
        error("simulated unsupported item script")
    end
    if name == "OnHide" and not allowHide then error("simulated transient failure") end
    counts[name] = (counts[name] or 0) + 1
end
function GameTooltip:ClearLines() end
hooksecurefunc = function(frame, method, callback)
    assert(frame == GameTooltip and method == "ClearLines")
    counts[method] = (counts[method] or 0) + 1
end
local ns = { state = { hookStats = { setters = 0 } }, api = {} }
for _, name in ipairs({"Print", "SafeCall", "GetItemIDFromLink", "ClearTurnInHover",
    "ClearShiftPinHints", "UpdateTurnInHover", "PinCurrentItem", "AddTooltipLines", "GetTooltipItem", "SettingEnabled"}) do
    ns.api[name] = function() end
end
assert(loadfile("QuestItemTracker/Tooltips/Hooks.lua"))("QuestItemTracker", ns)
assert(ns.api.InstallTooltipHook() == false)
assert(ns.api.InstallTooltipHook() == false)
assert(counts.OnTooltipCleared == 1 and counts.OnUpdate == 1 and counts.ClearLines == 1,
    "successful auxiliary hooks must not be installed twice")
assert(attempts.OnHide == 2 and not counts.OnHide, "failed auxiliary hook must remain retryable")
allowItems, allowHide = true, true
assert(ns.api.InstallTooltipHook() == true)
assert(counts.OnHide == 1 and counts.OnTooltipSetItem == 1 and counts.OnShow == 1)
assert(ns.api.InstallTooltipHook() == true)
assert(counts.OnTooltipCleared == 1 and counts.OnUpdate == 1 and counts.ClearLines == 1
    and counts.OnHide == 1 and counts.OnTooltipSetItem == 1 and counts.OnShow == 1)
print("PASS: tooltip installation retries preserve successful hooks and retry failures")
-- Partial primary/typed/setter success must remain retryable; successful
-- registrations and statistics must remain exactly once across all retries.
local scriptCounts, setterCounts, typedCounts = {}, {}, {}
local allowRest = false
local deferred, timerCalls
timerCalls = 0
C_Timer = { After = function(delay, callback)
    timerCalls = timerCalls + 1
    deferred = callback
end }
GameTooltip = {
    ClearLines = function() end, SetBagItem = function() end,
    SetHyperlink = function() end, SetItemByID = function() end,
}
function GameTooltip:HookScript(name, callback)
    if name == "OnShow" and not allowRest then error("transient OnShow failure") end
    scriptCounts[name] = (scriptCounts[name] or 0) + 1
end
hooksecurefunc = function(frame, method, callback)
    if method == "SetHyperlink" and not allowRest then error("transient setter failure") end
    setterCounts[method] = (setterCounts[method] or 0) + 1
end
Enum = { TooltipDataType = { Item = 1, Spell = 2 } }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, callback)
    if kind == 2 and not allowRest then error("transient spell failure") end
    typedCounts[kind] = (typedCounts[kind] or 0) + 1
end }
ns.state = { hookStats = { setters = 0 } }
assert(loadfile("QuestItemTracker/Tooltips/Hooks.lua"))("QuestItemTracker", ns)
assert(ns.api.InstallTooltipHook() == true)
assert(timerCalls == 1 and type(deferred) == "function", "partial registration did not queue a bounded retry")
assert(scriptCounts.OnTooltipSetItem == 1 and not scriptCounts.OnShow)
assert(setterCounts.SetBagItem == 1 and setterCounts.SetItemByID == 1 and not setterCounts.SetHyperlink)
assert(typedCounts[1] == 1 and not typedCounts[2])
assert(ns.api.InstallTooltipHook() == true)
assert(timerCalls == 1, "retries must not queue additional timers")
allowRest = true
deferred()
assert(scriptCounts.OnShow == 1 and setterCounts.SetHyperlink == 1 and typedCounts[2] == 1,
    "partially registered hooks did not recover")
assert(ns.api.InstallTooltipHook() == true)
for _, counts in ipairs({scriptCounts, setterCounts, typedCounts}) do
    for key, count in pairs(counts) do
        assert(count == 1, "duplicate successful registration: " .. tostring(key))
    end
end
assert(ns.state.hookStats.setters == 3, "setter statistics counted a retry as a new hook")
assert(timerCalls == 1)
print("PASS: partial typed, legacy and setter registrations recover without duplicates")
