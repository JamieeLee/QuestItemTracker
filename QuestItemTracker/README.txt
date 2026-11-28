Quest Item Tracker Forever (QITF) — WoW Forever
Created by JamieeLee | GPL-3.0

WHAT IS QITF?
Quest Item Tracker Forever adds useful quest information to item tooltips.
It identifies quest items, shows related quest names and levels, and gives
NEEDED / KEEP / SAFE TO DELETE guidance based on your character's quests
and the installed QuestieDB quest data.

INSTALLATION
1. Install through CurseForge (which should include QuestieDB), or extract
   the QuestItemTracker folder into Interface/AddOns from the GitHub ZIP.
2. For manual ZIP installs, install the standalone QuestieDB addon separately.
3. Enable both addons, then log in. No initial setup is necessary.
Full Questie is NOT required.

WHAT QITF RECOGNIZES
- Items needed for quest objectives or to cast quest-related spells.
- Items supplied by quest givers, required source items, and item-started quests.
- Quest-related event references (marked REVIEW if actual need is uncertain).
- Select miscellaneous quest rewards: shows where you earned them, without
  falsely labeling them required or disposable.
- Faction-appropriate future/repeatable quests, and your active quests.
- Quest progress uses carried items only. Bank stacks are scanned separately.
  While the personal bank is open, counts are live. After it closes or /reload,
  the last scanned bank counts are shown as cached with a check timestamp.
  Cached bank data may be stale if items change without another bank visit.

TOOLTIP PRESENTATION
- Quest names use the game's level-based difficulty colors.
- One concise NEEDED or teal KEEP decision appears above associated quests,
  without repeating ordinary active-quest status on each quest row.
  SAFE TO DELETE and uncertain decisions retain their data limitations.
  These are suggestions, not item-management actions.
- Known seasonal quests have a separate orange heading.
- Repeatable quests have a soft lavender heading; low-level quests are grouped.
- Matching city cloth quests share a compact FACTION TURN-INS row without
  losing their individual quest IDs or their distinct NPC destinations.
- The Quest Item Tracker Forever tooltip heading uses weathered copper.
- Horde / Alliance faction headings retain their own subdued accents.

TURN-IN INFORMATION
- For quest items with one or two matching quests, show known QuestieDB
  quest-finisher NPC/object names and zones beneath the quest.
- With three or more matching quests, hover the quest title row (including
  grouped "5 quests" text) to see known turn-ins in a side bubble without
  filling the main item tooltip.
- Holding Shift while hovering a quest item opens a separate Pinned panel
  beside the original tooltip. Its quest rows remain interactive as you move
  the cursor away from the item; releasing Shift closes the panel.
- Long NPC / zone names wrap onto readable lines.
- Show turn-in locations is ON by default. Show coordinates is OFF.
- With TomTom installed, QITF may show a read-only "Closest (continent)"
  hint, comparing known QuestieDB finisher positions on the player's
  continent using HereBeDragons or C_Map. Locations on other continents
  are ignored; incomplete location data suppresses the hint.
  QITF never creates or changes TomTom or RestedXP waypoints.
- Missing QuestieDB finisher data is omitted instead of guessed.

IDENTIFIERS AND UI COMPATIBILITY
- Show IDs is OFF by default.
- With stock WoW Forever tooltips, enabling it adds QITF-owned item and spell
  identifiers and relevant QITF quest IDs. Disabling it removes those additions;
  QITF does not suppress unrelated rows contributed by other addons.
- When EllesmereUI's known ID handler is detected, QITF disables its own
  Show IDs setting and displays "Handled by UI". Use that UI's own controls.
- Other custom UIs are not automatically detected. QITF does not rewrite,
  clear, hide, or resize native or external tooltip text to suppress IDs.
- Pinning, quest details, and normal tooltip formatting stay independent.

SETTINGS
Click the draggable minimap button, or type /qit options.
- Hover over a setting for an explanation.
- Opposing Horde/Alliance faction quests are always filtered; neutral quests remain visible.
- Show IDs (OFF by default): QITF item/spell/quest identifiers in stock UI;
  handled by EllesmereUI when that UI's ID provider is detected.
- Show quest levels and Show bag and bank counts (ON by default).
- Show turn-in locations (ON by default).
- Show coordinates (OFF by default).
Settings save automatically. The settings window remembers its position.
A Reload UI button appears beside Reset defaults. QITF greys it out when
EllesmereUI's known handler is detected, deferring to that UI's controls;
/reload is always an alternative. QITF does not modify other UI settings.
The single green/red status light reports required QuestieDB readiness.
Hover it to see QuestieDB and optional TomTom availability; disabled status
uses the current character where possible. An uncertain addon state is
reported as Unavailable rather than guessed. Optional TomTom never changes
QITF's green/red readiness or hides normal quest turn-in details.

OPTIONAL DIAGNOSTIC COMMANDS
/qit db          Database/index diagnostics
/qit quests      Active quests
/qit completed   Completed quest history
/qit history     Recorded quest events
/qit items       Seen item IDs
/qit scan        Native bag quest-item metadata
/qit import      Manual data refresh (normally automatic)

IMPORTANT
QITF never deletes, sells, or moves items.
SAFE TO DELETE is based only on currently known quest uses. Missing,
server-specific, or non-quest uses cannot be ruled out. When uncertain,
keep the item. QITF does not show SAFE TO DELETE until the full quest item
index is ready. Saved bank snapshots are per-character, Base64-encoded,
validated, and checksummed to discourage casual edits. This is obfuscation,
not proof of ownership or protection from deliberate tampering.
Quest history is character-specific; older completed quest dates may be
unknown when imported.

DOCUMENTATION / CHANGE HISTORY
https://github.com/JamieeLee/QuestItemTracker
All release changes belong in the repository's single CHANGELOG.md.
The README explains what QITF does; it is not the release history.

