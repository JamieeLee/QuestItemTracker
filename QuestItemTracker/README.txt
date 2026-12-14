Quest Item Tracker Forever (QITF) — World of Warcraft: Forever
Created by JamieeLee | GPL-3.0

ABOUT QITF
QITF adds quest information directly to item tooltips: relevant quests,
character progress, item quantities, recommendations, and known turn-in
locations. It is an informational addon, not an inventory manager.

Requires the standalone QuestieDB addon. Full Questie is NOT required.
TomTom is OPTIONAL and can add read-only closest-turn-in hints.
Normal quest information, turn-in locations, and pinning work without it.

INSTALLATION
1. Install through CurseForge or extract the QuestItemTracker folder
   from a GitHub release ZIP into:
   World of Warcraft\_forever_\Interface\AddOns\QuestItemTracker
2. Install QuestieDB alongside QITF when installing manually.
3. Enable both addons in WoW's AddOns menu and log in. No setup or
   manual quest-history import is normally required.
4. Keep SavedVariables when upgrading from an older QITF version.

QUEST ITEMS AND RECOMMENDATIONS
- Shows matching quest names, levels, active/completed status, and
  repeatable or low-level quest context when relevant.
- Recognizes collection items, quest starters, quest-giver-supplied items,
  required source items, and items used by quest-related spells.
- Uncertain event associations are marked REVIEW. Select quest rewards
  show their origin without being treated as required items.
- Automatically excludes future quests explicitly restricted to another
  faction, race, or class. Unrestricted quests and quests already accepted
  remain visible. Missing restriction data does not hide quests.
- NEEDED means a current quest uses the item; KEEP means a known future
  or repeatable quest can use it.
- SAFE TO DELETE only applies when all known quests requiring the item
  are complete, the QuestieDB item index is ready, and the current quest
  log is readable, including the names needed to check active item
  objectives. It is NOT a guarantee of no other item uses.
- QuestieDB relationships do not specify a reliable required quantity
  by themselves. Have/Need appears only for verified live objectives.
- Quest history and bank snapshots are saved separately for each character.

INVENTORY AND BANK COUNTS
- Carried quest progress NEVER includes banked items.
- Personal-bank counts are live while the bank is open; after it closes,
  the last verified quantities may appear as cached with a timestamp.
- Cached totals can become stale. Remote/account storage is not tracked.
- If the client returns incomplete or invalid bag stack data, QITF
  displays Carrying unavailable and unknown quest progress rather than
  treating an unreadable stack as one item.
- Incomplete bank scans do not overwrite the last verified bank cache.
  Saved snapshots are validated, Base64-encoded, and checksummed;
  this is data integrity/obfuscation, not security or proof of ownership.

TOOLTIPS AND TURN-IN LOCATIONS
- The normal item tooltip remains owned by WoW or the active inventory UI.
- Quest names use native difficulty colors. Repeatable, seasonal, low-level,
  and grouped faction turn-ins have distinct, restrained headings.
- Known quest-finisher NPC/object names and zones appear inline when
  there are few quest matches.
- For grouped quests, hover the quest title to see their individual
  destinations in the separate details bubble.
- A single quest with multiple possible finishers also offers the full
  destination list in that details bubble.
- A small ⬆ cue marks grouped faction turn-in rows with five or more quests,
  reminding players that Shift-pinning is available.
- Hold Shift over an item to open a separate interactive Pinned panel;
  hover its quest rows for destinations and release Shift to close it.
- On the stock UI the pinned panel has an aged-gold border; its smaller
  details panel uses a thinner matching outline. With compatible EllesmereUI
  styling, both panels, settings and diagnostics inherit backgrounds and
  borders; QITF's text and layout remain unchanged.
- Known coordinates are optional (OFF by default).
- Known turn-in locations and coordinates do not require TomTom.

OPTIONAL TOMTOM INTEGRATION
- Install and enable TomTom alongside QITF if you want optional nearest
  turn-in hints; there is no extra QITF setup.
- With TomTom active and compatible HereBeDragons or C_Map world-position
  data, grouped faction turn-ins may show Closest (continent): NPC, Zone.
- The hint uses verified QuestieDB finisher positions on the player's
  current continent. Missing or incomparable locations suppress it.
- This is NOT a TomTom arrow or waypoint. QITF never creates, moves,
  replaces, or clears TomTom or RestedXP waypoints.
- Without TomTom, normal quest information, turn-in NPCs/zones,
  Shift-pinning, and optional coordinates continue to work.
- The settings status light shows optional TomTom availability separately
  from required QuestieDB readiness.

SETTINGS AND UI COMPATIBILITY
Open settings with the movable minimap book icon. No slash commands
are required for normal use.
Defaults:
  Show IDs                 OFF
  Show quest levels        ON
  Inventory display        Bags + Bank (Bags only, Hide counts)
  Show turn-in locations   ON
  Show coordinates         OFF

Settings save automatically, with hover explanations and Reset defaults.
The options window remembers its position. Reload UI is available on
stock WoW, with another UI's control taking precedence when detected.

Stock Show IDs adds QITF-owned item, spell, and quest identifiers. When
EllesmereUI's known ID handler is present, its own controls take priority
and QITF labels the disabled option Handled by UI. The matching Reload UI
button is also delegated when that UI owns it. QITF does not alter other
addons' text or change their saved settings.

One green/red indicator reports required QuestieDB readiness; hover it
for diagnostics and optional TomTom status. TomTom is never required
for normal tooltip information. Faction, race, and class filtering is automatic.

LIMITATIONS
QITF never sells, deletes, or moves items. SAFE TO DELETE refers only
to known quest uses; crafting, collection, trading, custom server data,
and other non-quest uses may not be covered. If uncertain, keep the item.
Imported completed-quest history may lack original completion dates.
Legacy account-wide history from older versions is assigned once to the
first character that logs in after upgrading.
QITF is tested with the stock Forever UI and EllesmereUI. Other custom
interfaces may behave differently; report compatibility issues with UI
name, addon versions, and reproduction steps.

PROJECT / RELEASE HISTORY
https://github.com/JamieeLee/QuestItemTracker
https://www.curseforge.com/wow/addons/quest-item-tracker-forever
Release history is maintained in the repository's CHANGELOG.md.
Advanced troubleshooting commands are documented in COMMANDS.md at
https://github.com/JamieeLee/QuestItemTracker/blob/main/COMMANDS.md
