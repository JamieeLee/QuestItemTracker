# Quest Item Tracker Forever (QITF)

**Know what to keep. Just hover and play.**

Quest Item Tracker Forever is a lightweight addon for **World of Warcraft: Forever**. It adds quest-related information directly to item tooltips, showing which quests use an item, how many you carry, and whether a known quest use makes it worth keeping.

QITF requires the standalone **[QuestieDB](https://www.curseforge.com/wow/addons/questiedb)** data addon. **Full Questie is not required.** QITF does not manage your inventory, track routes, or automate item decisions.

## Features

- **Quest-aware tooltips:** See associated quests, quest levels, active or completed status, and item requirements when the game provides a verified quantity.
- **Item recommendations:** Concise **NEEDED**, **KEEP**, **SAFE TO DELETE**, **REVIEW**, and **QUEST REWARD** information, limited to known quest uses.
- **Broad quest-item detection:** Recognizes collection objectives, quest-starting items, quest-giver-supplied items, required source items, and spell-use items. Event references are distinguished from confirmed requirements.
- **Character-aware results:** Automatically excludes quests restricted to another faction, race, or class. Unrestricted, unknown-restriction, and already-accepted quests remain visible.
- **Automatic quest history:** Maintains character-specific active/completed quest records and repeatable-quest context without manual imports.
- **Inventory display:** Choose **Bags + Bank** (default), **Bags only**, or **Hide counts**. Personal-bank snapshots continue to update in all modes; cached bank values include a last-checked time when visible.
- **Turn-in locations:** Shows known NPC/object finishers and zones. Groups related faction turn-ins without losing their distinct destinations.
- **Shift-pinned details:** Hold **Shift** while hovering a quest item to keep its information open in a separate interactive panel. A compact **⬆** indicator marks grouped faction turn-ins with five or more quests. Hover a quest row to inspect additional turn-in locations.
- **Optional TomTom integration:** When TomTom is enabled and compatible position data is available, QITF can show a read-only **Closest (continent)** turn-in hint for grouped faction quests. It never changes navigation waypoints.
- **Minimal settings:** Four checkboxes and a compact three-choice inventory selector, a movable minimap button, and a small required-dependency status light. Unrelated items are left alone. No slash commands are required for normal use.

## Understanding the recommendations

| Label | Meaning |
| --- | --- |
| **NEEDED** | A currently active quest uses the item. |
| **KEEP** | A known future or repeatable quest can use it. |
| **SAFE TO DELETE** | All known quests requiring the item are completed, with a fully built item index and a readable current quest log. |
| **REVIEW** | A quest/event reference exists, but the item requirement is unconfirmed. |
| **QUEST REWARD** | The item is associated with a quest reward; that alone does not mean it must be kept. |

**SAFE TO DELETE is limited to known quest uses.** It does not guarantee that an item has no crafting, trading, collection, or server-specific purpose. If the quest index is incomplete, the quest log cannot be read reliably, or active item objectives cannot be compared with a resolved item name, QITF withholds deletion advice.

**Have/Need quantities** are displayed only when a valid live quest objective provides the required amount. QuestieDB item associations identify *which* quests use an item; they do not establish a numerical requirement by themselves.

Carried counts also fail safely: if the game returns incomplete stack information, QITF displays **Carrying unavailable** and uses **?** for uncertain carried quest progress rather than guessing. Bank values remain separate and may still be shown when previously verified.

QITF **never sells, deletes, moves, or automatically discards items**. When uncertain, keep the item.

## Requirements and installation

- **World of Warcraft: Forever** — interface `16001`
- **[QuestieDB](https://www.curseforge.com/wow/addons/questiedb)** — required for quest data, but not the full Questie addon
- **TomTom** — **optional**, for additional closest-turn-in hints; normal quest tooltips and turn-in locations work without it

1. Install [QITF through CurseForge](https://www.curseforge.com/wow/addons/quest-item-tracker-forever), or download a ZIP from [GitHub Releases](https://github.com/JamieeLee/QuestItemTracker/releases).
2. For a manual ZIP install, extract the **`QuestItemTracker`** folder to `World of Warcraft\_forever_\Interface\AddOns\QuestItemTracker`. Install the standalone **`QuestieDB`** folder alongside it in the same `AddOns` directory.
3. Enable both QITF and QuestieDB in WoW's AddOns menu, then log in.
4. Hover a quest-related item. QITF synchronizes character quest history and builds its quest-item index automatically.

CurseForge can resolve the declared QuestieDB dependency. **To use the optional TomTom hints, install and enable TomTom too; no special QITF setup is needed.** If QITF's status indicator is red, hover it for the reason QuestieDB is unavailable. For updates, replace the addon files but retain your existing SavedVariables.

## Tooltip and Shift-pinning

QITF adds a compact section beneath the item's normal tooltip without replacing the game's item description. Quest names retain the game's difficulty colors; repeatable, seasonal, low-level, and faction turn-ins are grouped where useful.

Known finishers are shown inline for smaller quest groups. For crowded groups, hover the quest name to see their turn-in locations in a separate details box. A single quest with several possible finishers can also expose the additional locations this way.

A small **⬆** glyph appears beside grouped faction turn-in rows containing five or more quests as a visual reminder of the Shift-pinning feature. While hovering an item, hold **Shift** to open its separate **Pinned** panel. The pinned quest rows remain interactive even when the original item tooltip disappears. Release Shift to close the panel. On the stock UI, the pinned panel and its smaller turn-in details box have matching aged-gold outlines. When compatible EllesmereUI styling is available, these panels, settings and diagnostics inherit its backgrounds and borders without changing QITF's text or layout.

## Optional TomTom integration

QITF supports **TomTom as an optional companion addon**. With TomTom enabled, QITF may display a **Closest (continent): NPC, Zone** hint beneath grouped faction turn-in quests. It uses known QuestieDB finisher positions and compatible HereBeDragons or WoW `C_Map` world-position data to identify the nearest verified destination **on your current continent**.

This is a **read-only hint**, not a TomTom arrow or waypoint. QITF does not create, move, replace, or delete TomTom or RestedXP waypoints. If coordinates are missing or cannot be compared reliably, the closest hint is omitted rather than guessed.

**TomTom is not required.** Without it, you still get normal quest-item information, known turn-in NPCs and zones, Shift-pinning, and optional coordinates. The settings status light also reports whether TomTom is available; its absence does not change the required QuestieDB readiness status.

## Settings

Click the movable book icon by the minimap to open QITF settings.

| Option | Default |
| --- | --- |
| Show IDs | Off |
| Show quest levels | On |
| Inventory display | Bags + Bank (or Bags only, Hide counts) |
| Show turn-in locations | On |
| Show coordinates | Off |

Settings save automatically. The inventory choice only controls summary visibility: it never removes bank snapshots, changes KEEP/DELETE advice, or hides live quest objective **Have/Need** progress. Existing players who disabled the old bag/bank breakdown start in **Bags only**. The settings window remembers its position, and **Reset defaults** restores its standard options and placement.

On stock WoW, **Show IDs** adds QITF-owned item, spell, and relevant quest IDs. When the supported EllesmereUI ID handler is detected, its own controls take precedence and QITF displays **Handled by UI**. QITF does not rewrite, hide, or resize another addon's tooltip text.

A **Reload UI** button is available on the stock UI. When the recognized EllesmereUI handler owns that control, QITF disables its duplicate and points to that UI; `/reload` remains available.

The settings light reports **QuestieDB** readiness (green/red). Hover for dependency details and optional **TomTom** status. Click the light to open advanced diagnostics; its tools print results in chat and do not replace the existing slash commands. Missing TomTom does not prevent ordinary item tooltips or turn-in location listings. Faction, race, and class filtering are automatic and have no separate checkbox.

## Limitations

- QITF depends on the coverage and accuracy of the installed QuestieDB and the APIs exposed by your Forever client. Server-specific quests or unusual item uses may not be fully represented.
- A personal bank is scanned while open. Its last verified snapshot may be shown as **cached** after closing, reloading, or relogging; cached counts can become stale. Remote and account-wide storage are not included.
- If bag or quest data is temporarily incomplete, QITF displays reduced or unavailable information rather than inventing exact values.
- Older completed quests imported from the client may not have recoverable completion dates. Legacy account-wide history from older versions is assigned once to the first character that logs in after upgrading.
- QITF is tested with the stock Forever UI and EllesmereUI. Other custom interfaces may behave differently; please report compatibility issues with the UI name, addon versions, and reproduction steps.
- Known locations and closest-location hints are informational; missing or incomparable coordinates are not guessed.

## Project links

- [CurseForge — Quest Item Tracker Forever](https://www.curseforge.com/wow/addons/quest-item-tracker-forever)
- [Changelog](CHANGELOG.md) — complete version history
- [Optional commands](COMMANDS.md) — troubleshooting and advanced diagnostics; not needed for normal play
- [GitHub releases](https://github.com/JamieeLee/QuestItemTracker/releases) — downloadable builds
- [Issues](https://github.com/JamieeLee/QuestItemTracker/issues) — bug reports and suggestions

Maintained by **JamieeLee**. Licensed under **GPL-3.0**.
