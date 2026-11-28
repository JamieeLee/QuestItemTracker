Quest Item Tracker Forever (QITF) — World of Warcraft: Forever
Created by JamieeLee | GPL-3.0

ABOUT QITF
QITF adds quest information directly to item tooltips: relevant quests,
character progress, item quantities, recommendations, and known turn-in
locations. It is an informational addon, not an inventory manager.

Requires the standalone QuestieDB addon. Full Questie is NOT required.
TomTom is optional and is used only for compatible read-only location hints.

INSTALLATION
1. Install through CurseForge or extract the QuestItemTracker folder into
   World of Warcraft/Interface/AddOns from a GitHub release ZIP.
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
- Automatically excludes quests explicitly restricted to the opposing
  faction. Neutral quests and quests already accepted remain visible.
- NEEDED means a current quest uses the item; KEEP means a known future
  or repeatable quest can use it.
- SAFE TO DELETE only applies when all known quests requiring the item
  are complete, the QuestieDB item index is ready, and the current quest
  log is readable. It is NOT a guarantee of no other item uses.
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
- Hold Shift over an item to open a separate interactive Pinned panel;
  hover its quest rows for destinations and release Shift to close it.
- The pinned panel has an aged-gold border; its smaller details panel
  uses a thinner matching outline.
- Known coordinates are optional (OFF by default).
- With optional TomTom and compatible HereBeDragons/C_Map positioning,
  grouped faction turn-ins may show a read-only Closest (continent) hint
  when all relevant coordinates can be compared safely.
  QITF never creates, modifies, or removes navigation waypoints.

SETTINGS AND UI COMPATIBILITY
Open settings using the movable minimap book icon or /qit options.
Defaults:
  Show IDs                 OFF
  Show quest levels        ON
  Show bag and bank counts ON
  Show turn-in locations   ON
  Show coordinates         OFF

Settings save automatically, with hover explanations and Reset defaults.
The options window remembers its position. Reload UI is available on
stock WoW; /reload is always an alternative.

Stock Show IDs adds QITF-owned item, spell, and quest identifiers. When
EllesmereUI's known ID handler is present, its own controls take priority
and QITF labels the disabled option Handled by UI. The matching Reload UI
button is also delegated when that UI owns it. QITF does not alter other
addons' text or change their saved settings.

One green/red indicator reports required QuestieDB readiness; hover it
for diagnostics and optional TomTom status. TomTom is never required
for normal tooltip information. Faction filtering is automatic.

OPTIONAL COMMANDS
/qit options      Settings (also /qit, /qit settings, /qit config)
/qit db           Database/index/API diagnostics
/qit quests       Active quests
/qit completed    Completed quests (optional text filter)
/qit history      Quest history events (optional text filter)
/qit items        Seen item records
/qit scan         Native bag quest-item metadata
/qit pin          Shift-pin diagnostics
/qit import       Manual quest history refresh

LIMITATIONS
QITF never sells, deletes, or moves items. SAFE TO DELETE refers only
to known quest uses; crafting, collection, trading, custom server data,
and other non-quest uses may not be covered. If uncertain, keep the item.
Imported completed-quest history may lack original completion dates.

PROJECT / RELEASE HISTORY
https://github.com/JamieeLee/QuestItemTracker
https://www.curseforge.com/wow/addons/quest-item-tracker-forever
Release history is maintained in the repository's CHANGELOG.md.
