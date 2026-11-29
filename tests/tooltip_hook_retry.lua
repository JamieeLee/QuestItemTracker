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
    "UpdateTurnInHover", "PinCurrentItem", "AddTooltipLines", "GetTooltipItem", "SettingEnabled"}) do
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
