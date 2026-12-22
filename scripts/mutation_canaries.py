#!/usr/bin/env python3
"""Mutation canaries: require targeted tests to detect intentionally reintroduced bugs.

Defective modules are made only in throwaway directories; shipping files remain untouched.
A passing canary means that the broken implementation FAILED its focused test as expected.
"""
from dataclasses import dataclass
from pathlib import Path
from tempfile import TemporaryDirectory
import shutil
import subprocess

@dataclass(frozen=True)
class Canary:
    name: str
    file: str
    good: str
    bad: str
    test: str
    expected_error: str

CASES = [
    Canary(
        "live QuestieDB correction ignored",
        "QuestItemTracker/Core/QuestData.lua",
        "if changed.Quest or changed.Item then QueueQuestItemIndexRebuild() end",
        "if false then QueueQuestItemIndexRebuild() end",
        "tests/faction_and_source_items.lua",
        "old index stayed authoritative",
    ),
    Canary(
        "stale quest-item relations retained during refresh",
        "QuestItemTracker/Core/QuestData.lua",
        "S.itemQuestIndex = {}\n    S.dbIndexReady = false",
        "S.dbIndexReady = false",
        "tests/faction_and_source_items.lua",
        "stale reverse relations survived invalidation",
    ),
    Canary(
        "hidden inventory leaks carrying summary",
        "QuestItemTracker/Tooltips/Render.lua",
        'elseif InventoryDisplayMode() == "bags" then',
        'elseif InventoryDisplayMode() == "bags" or InventoryDisplayMode() == "off" then',
        "tests/minimap_options.lua",
        "Hide counts leaked bag or bank summary",
    ),
    Canary(
        "Bags only leaks cached-bank details",
        "QuestItemTracker/Tooltips/Render.lua",
        'if InventoryDisplayMode() == "all" then',
        'if InventoryDisplayMode() ~= "off" then',
        "tests/minimap_options.lua",
        "Bags only must never leak cached bank details",
    ),
    Canary(
        "race-specific filter bypassed on same faction",
        "QuestItemTracker/Core/Settings.lua",
        "and not MasksIntersect(requiredRaces, raceMask) then",
        "and false and not MasksIntersect(requiredRaces, raceMask) then",
        "tests/character_eligibility.lua",
        "eligibility oracle mismatch",
    ),
    Canary(
        "class-specific filter bypassed",
        "QuestItemTracker/Core/Settings.lua",
        "and not MasksIntersect(requiredClasses, classMask) then",
        "and false and not MasksIntersect(requiredClasses, classMask) then",
        "tests/character_eligibility.lua",
        "eligibility oracle mismatch",
    ),
    Canary(
        "accepted quest override removed",
        "QuestItemTracker/Core/Settings.lua",
        "if activeMap and activeMap[questID] then return true end",
        "if false and activeMap and activeMap[questID] then return true end",
        "tests/character_eligibility.lua",
        "accepted quest hidden despite current quest log",
    ),
    Canary(
        "Forever high-bit races truncated to 32-bit masks",
        "QuestItemTracker/Core/Settings.lua",
        "a, b = math.floor(a), math.floor(b)",
        "a, b = math.floor(a) % 4294967296, math.floor(b) % 4294967296",
        "tests/character_eligibility.lua",
        "eligibility oracle mismatch",
    ),
    Canary(
        "class ID fallback shifted by one",
        "QuestItemTracker/Core/Settings.lua",
        "classMask = 2 ^ (classID - 1)",
        "classMask = 2 ^ classID",
        "tests/character_eligibility.lua",
        "numeric class-ID fallback failed",
    ),
    Canary(
        "QuestieDB icon interpreted as quantity",
        "QuestItemTracker/Core/QuestData.lua",
        'add(row[1], questID, "database objective")',
        'add(row[1], questID, "database objective", tonumber(row[3]))',
        "tests/audit_regressions.lua",
        "QuestieDB item icon ID incorrectly created a required quantity",
    ),
    Canary(
        "unknown carried stack claimed reliable",
        "QuestItemTracker/Core/Inventory.lua",
        "if not reliable then carryingReliable = false end",
        "if false and not reliable then carryingReliable = false end",
        "tests/inventory_quantities.lua",
        "invalid stack metadata became a known quantity",
    ),
    Canary(
        "malformed quest-log row claimed reliable",
        "QuestItemTracker/Core/History.lua",
        "if not id or id <= 0 or id > 1000000000 or id ~= math.floor(id) then\n                reliable = false",
        "if not id or id <= 0 or id > 1000000000 or id ~= math.floor(id) then\n                reliable = true",
        "tests/quest_log_readiness.lua",
        "noid snapshot must not reconcile",
    ),
    Canary(
        "single-quest extra destinations lost",
        "QuestItemTracker/Tooltips/Render.lua",
        "if #hoverRows > 0 then S.turnInHoverRows[tooltip] = hoverRows end",
        "if crowded and #hoverRows > 0 then S.turnInHoverRows[tooltip] = hoverRows end",
        "tests/minimap_options.lua",
        "single quest omitted destinations must be inspectable",
    ),
    Canary(
        "count-first objective name lost",
        "QuestItemTracker/Core/QuestData.lua",
        "and (matchesAfterName or prefixedName == lowerName)",
        "and matchesAfterName",
        "tests/audit_regressions.lua",
        "count-first objective wording did not match the exact item name",
    ),
    Canary(
        "unreliable log advises deletion",
        "QuestItemTracker/Tooltips/Render.lua",
        "if (partial or questLogReliable == false or not objectiveNamesReliable) and recommendation",
        "if (partial or not objectiveNamesReliable) and recommendation",
        "tests/faction_and_source_items.lua",
        "unreadable quest log must suppress SAFE TO DELETE",
    ),
    Canary(
        "unreadable objectives claimed reliable",
        "QuestItemTracker/Core/History.lua",
        'if type(objectives) ~= "table" then\n                    reliable = false',
        'if type(objectives) ~= "table" then\n                    reliable = true',
        "tests/faction_and_source_items.lua",
        "objective read failure must suppress deletion advice",
    ),
    Canary(
        "failed relation lookup claimed complete",
        "QuestItemTracker/Core/QuestData.lua",
        "S.dbIndexReady = not S.dbIndexFailed",
        "S.dbIndexReady = true",
        "tests/faction_and_source_items.lua",
        "failed index lookup must not establish readiness",
    ),
    Canary(
        "unresolved objective names advise deletion",
        "QuestItemTracker/Tooltips/Render.lua",
        "if (partial or questLogReliable == false or not objectiveNamesReliable) and recommendation",
        "if (partial or questLogReliable == false) and recommendation",
        "tests/faction_and_source_items.lua",
        "missing objective text must continue blocking SAFE TO DELETE",
    ),
    Canary(
        "partial primary registration prevents retry",
        "QuestItemTracker/Tooltips/Hooks.lua",
        "local function InstallTooltipHook()\n    retryNeeded = false",
        "local function InstallTooltipHook()\n    if S.tooltipHooked then return true end\n    retryNeeded = false",
        "tests/tooltip_hook_retry.lua",
        "partially registered hooks did not recover",
    ),
    Canary(
        "failed bank read silently treated as empty slot",
        "QuestItemTracker/Core/Inventory.lua",
        "local ok, rawID = pcall(C_Container.GetContainerItemID, bag, slot)\n            if not ok then return false end",
        "local ok, rawID = pcall(C_Container.GetContainerItemID, bag, slot)\n            if not ok then rawID = nil end",
        "tests/bank_edgecases.lua",
        "failed bank item-ID read must retain old cache",
    ),
]

def main():
    root = Path(__file__).resolve().parents[1]
    for case in CASES:
        with TemporaryDirectory(prefix="qitf-mutation-") as work:
            sandbox = Path(work)
            shutil.copytree(root / "QuestItemTracker", sandbox / "QuestItemTracker")
            shutil.copytree(root / "tests", sandbox / "tests")
            target = sandbox / case.file
            source = target.read_text(encoding="utf-8")
            matches = source.count(case.good)
            if matches != 1:
                raise AssertionError(
                    f"{case.name}: expected exactly one mutation point, found {matches}"
                )
            target.write_text(source.replace(case.good, case.bad, 1), encoding="utf-8")
            result = subprocess.run(
                ["lua5.3", case.test],
                cwd=sandbox,
                capture_output=True,
                text=True,
                timeout=30,
                check=False,
            )
            output = result.stdout + result.stderr
            if result.returncode == 0:
                raise AssertionError(f"{case.name}: BROKEN implementation unexpectedly passed")
            if case.expected_error not in output:
                raise AssertionError(
                    f"{case.name}: test failed for the WRONG reason:\n{output[-2000:]}"
                )
            print(f"DETECTED: {case.name}")
    print(f"MUTATION CANARIES PASS: {len(CASES)} deliberately reintroduced bugs detected")

if __name__ == "__main__":
    main()
