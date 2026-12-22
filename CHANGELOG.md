# Changelog

Release history for **Quest Item Tracker Forever (QIT)**, newest first.

## [0.8.7] - 2026-12-22

### Compatibility
- Support QuestieDB 1.1.16 live database corrections. Quest-item data refreshes automatically when relevant quest or item records change.
- Keep deletion advice conservative during a database refresh and close pinned details when their information becomes outdated.
- Retain compatibility with older QuestieDB versions.

## [0.8.7-beta.1] - 2026-12-22

### Compatibility
- Support QuestieDB 1.1.16 live database corrections. Quest-item data is refreshed automatically when corrections change relevant quest or item records, while deletion advice remains conservative during the refresh.
- Retain support for older QuestieDB versions without the new notification API.

## [0.8.6] - 2026-12-14

### Improvements
- Add a compact Shift-key cue beside grouped faction turn-ins containing five or more quests, without adding another tooltip row.
- Improve turn-in location alignment and consistency between regular and pinned tooltips.

### Compatibility
- Inherit supported EllesmereUI background and border styling for the pinned information, turn-in details, settings and diagnostics panels while preserving QITF's text and layout.
- Retain the original QITF appearance when EllesmereUI is unavailable.

## [0.8.6-beta.1] - 2026-12-14

### Improvements
- Add a compact Shift-key cue beside grouped faction turn-ins containing five or more quests, without adding another tooltip row.
- Improve turn-in location alignment and consistency between regular and pinned tooltips.

### Compatibility
- Inherit supported EllesmereUI background and border styling for the pinned information, turn-in details, settings and diagnostics panels while preserving QITF's text and layout.
- Retain the original QITF appearance when EllesmereUI is unavailable.

## [0.8.5] - 2026-12-11

### Compatibility
- Adopt QuestieDB's named contract-6 API and stop using deprecated global quest, item, NPC, and object database shortcuts.
- Keep compatibility with older QuestieDB releases; a successful named contract request no longer needs the deprecated RequireContract method.

### Bug Fixes
- Avoid the broad incomplete-objectives warning on independently verified NEEDED or KEEP items. Continue blocking SAFE TO DELETE and warning on ambiguous items when quest data is incomplete.

### Validation
- Full Lua 5.1/5.3, mock, stress, mutation, and package checks.
- Regressions and real QuestieDB integration across all 16 character profiles on both the older pinned library and published QuestieDB 1.1.13; direct contract-6 smoke test without deprecated globals.

## [0.8.5-beta.3] - 2026-12-11

### Compatibility
- Named contract-6 libraries are validated by the successful accessor request; no longer require the legacy `RequireContract` method on the modern path.
- Continue checking `RequireContract(4)` on pre-1.1.12 QuestieDB installations.

### Validation
- Added an explicit modern-library fixture without legacy contract methods or database globals.
- Run an additional smoke test against the pinned QuestieDB 1.1.13 API, alongside the existing full legacy real-database matrix.

## [0.8.5-beta.2] - 2026-12-11

### Bug Fixes
- Suppress the broad "Active item objectives incomplete" warning when QITF has positively established that the hovered item is NEEDED or should be KEPT. Another active quest's incomplete objective must not clutter unrelated tooltips.
- Preserve the strict requirement for complete objective evidence before declaring an item SAFE TO DELETE; ambiguous items continue showing the warning.

### Validation
- Added regression coverage for confirmed NEEDED, confirmed KEEP, ambiguous references, blocked deletion, and recovery when objective data becomes readable.

## [0.8.5-beta.1] - 2026-12-11

### Compatibility
- Request QuestieDB contract 6 once by addon name when `GetLibQuestieDB` is available, retaining the legacy library fallback for pre-1.1.12 installations.
- Read quest, item, NPC, and object data through the contracted library rather than global database shortcuts.
- Keep conservative missing-database behavior and the existing contract validation.

### Validation
- Extend mock tests for both old and new library access, with legacy global database shortcuts explicitly absent in the modern fixture.

## [0.8.4] - 2026-12-05

### Improvements
- Added a separate Advanced Diagnostics panel, opened by clicking the existing QuestieDB status indicator. The main settings layout is unchanged.
- Added quick access to the existing database/API, active and completed quest, history, item, bag scan, pin and manual refresh diagnostics. Results continue to appear in chat; the original slash commands remain available.
- Added brief QITF chat confirmations when the diagnostics panel opens or closes.

### Compatibility
- Retained the dependency-status hover tooltip, including QuestieDB and optional TomTom information.
- The diagnostics panel remains accessible if QuestieDB is missing or disabled; closing settings also closes diagnostics.

### Validation
- Added regression tests for opening, closing, button routing, missing database behavior, and chat notifications.

## [0.8.4-beta.1] - 2026-12-04

### Improvements
- Added a clickable dependency-status light that opens advanced diagnostic tools without changing the settings layout. Opening and closing the panel also displays a brief QITF chat confirmation.
- Added direct access to existing quest, inventory, history, and troubleshooting commands from a separate panel. Slash commands remain available.

### Compatibility
- Preserved existing QuestieDB and optional TomTom status reporting, including when the required database is unavailable.

## [0.8.3] - 2026-11-29

### Improvements
- Strengthened item-retention safeguards. **SAFE TO DELETE** is withheld whenever the quest index, current quest log, or item objective information is incomplete. Confirmed quest uses remain visible.
- Updated installation guidance, settings documentation, and command help to reflect current inventory display options, automatic character eligibility filtering, and quest-history synchronization.

### Bug Fixes
- Prevented premature deletion advice when an item name has not loaded or an active item objective has missing or unreadable text.
- Prevented incomplete QuestieDB relationship reads from being treated as a complete item index.

### Compatibility
- Improved tooltip initialization and recovery after partial callback registration failures, avoiding duplicate callbacks while retaining supported stock and custom UI tooltip paths.
- Strengthened Lua compatibility and release package validation.

## [0.8.3-beta.3] - 2026-11-29

### Improvements
- Withhold **SAFE TO DELETE** when item names or active item objective text are unavailable, while preserving verified quest requirements.
- Retain safeguards against incomplete quest-log data and QuestieDB indexing failures.
- Update documentation and command help to reflect current inventory options and automatic character eligibility filtering.

### Compatibility
- Allow partially registered tooltip hooks to recover without duplicate callbacks.
- Strengthen Lua compatibility and release artwork validation.

## [0.8.3-beta.2] - 2026-11-29

### Improvements
- Withhold **SAFE TO DELETE** when active quest objectives cannot be read or the QuestieDB item index is incomplete. Verified quest uses remain visible.
- Update the bundled documentation and command help to reflect current inventory options and automatic character eligibility filtering.

### Compatibility
- Improve tooltip initialization safeguards to prevent duplicate callbacks after partial hook registration failures.

## [0.8.3-beta.1] - 2026-11-28

- **Maintenance:** Clarify required character initialization, remove a redundant history assignment, and document automatic faction, race, and class filtering and the manual import command.
- **Tooltip compatibility:** Make auxiliary tooltip hook registration idempotent across failed initialization attempts while retaining all existing item and spell hook paths.

## [0.8.2] - 2026-11-28

- **Character-appropriate quests:** Automatically exclude future quests that explicitly require the opposing faction, another race, or another class. Keep unrestricted quests and quests already accepted by your character visible. Unavailable restriction data does not hide potentially valid quest uses.
- **Accurate quest quantities:** Stop interpreting QuestieDB item icons as required quantities. Show **Have / Need** only for validated live quest objectives, including objectives written with the count before or after the item name.
- **Safer item guidance:** Preserve active quest history when the quest log is incomplete; suppress **SAFE TO DELETE** while the quest log is unreliable or the quest index is incomplete. Ineligible quests no longer influence an item's KEEP/DELETE recommendation.
- **Inventory and bank:** Reject invalid bag counts and incomplete bank scans instead of inventing item quantities. Keep personal-bank snapshots intact; clearly label cached values rather than treating a closed bank as empty.
- **Inventory display choices:** Choose **Bags + Bank** (default), **Bags only**, or **Hide counts**. Older disabled bag/bank breakdown settings retain their carrying-only appearance. All choices preserve cached bank data and quest progress.
- **Turn-in details and pinning:** Reveal every known turn-in location for quests with multiple finishers, and use matching aged-gold borders for pinned and turn-in detail panels.
- **Settings polish:** Four consistent gold section headings and three subtle bronze dividers, with enough padding for clear grouping and no changes to existing gameplay settings.
- **Validation:** Automated regression suites cover 6,087 genuine corrected Forever QuestieDB quests, 4,040 item IDs, ten race/class profiles, 120,000 simulated quest-item states, repeated UI/inventory stress cases, and 14 mutation tests that deliberately introduce known regressions.

## [0.8.2-beta.1] - 2026-11-28

- **Quest-item requirements:** Correct QuestieDB objective parsing so icon IDs are never mistaken for required quantities. Show numerical Have/Need progress only when a valid live quest objective supplies the requirement.
- **Quest history:** Treat incomplete or malformed quest-log entries as unreliable. Preserve previously active quests and suppress SAFE TO DELETE advice until current quest status can be verified.
- **Bag and bank counts:** Display unknown carried quantities instead of assuming missing stack information means one item. Reject invalid container sizes and failed slot reads; preserve verified bank snapshots without producing inaccurate combined totals.
- **Inventory display:** Replace the bag/bank checkbox with Bags + Bank (default), Bags only, and Hide counts. Map the old disabled breakdown to Bags only; preserve bank snapshots, quest Have/Need progress, and retention decisions for all display modes.
- **Settings polish:** Use four equally styled gold section headers — Identifiers, Tooltip Display, Inventory Display, Turn-in Information — with three matching bronze rules and small gold center accents. Increase vertical padding for the four-section layout without changing panel width or settings behavior.
- **Objective matching:** Support both "Item: 3/8" and "3/8 Item" formats with exact item-name matching.
- **Turn-in details:** Make every known destination accessible for quests with multiple finishers, including items associated with a single quest.
- **Tooltip styling:** Give secondary turn-in details a subtle 1px aged-gold border matching the 2px Shift-pinned panel border.
- **Testing:** Expand regression and fault-injection coverage for quest history, item quantities, bank recovery, destination popups, and repeated hovering. Verify all 6,087 quests and 4,040 quest-associated items in the corrected Forever QuestieDB source, including Horde/Alliance eligibility and simulated quest states.

## [0.8.1] - 2026-11-28

- **Faction-aware recommendations:** Automatically exclude explicitly opposing-faction quest associations while retaining neutral quests and currently accepted quests.
- **Conservative deletion advice:** Suppress SAFE TO DELETE when the live quest log is unavailable or incomplete. Preserve active quest history until a reliable snapshot can be read.
- **Settings:** Reduce the panel to five clearly labeled options and remove the redundant "Changes apply on next hover" footer. Preserve contextual Reload UI guidance when another UI owns that control.
- **Data integrity:** Validate saved minimap positions and migrate the obsolete faction-filter setting without affecting bank counts or Shift-pinned tooltips.
- **Testing:** Expand quest-history, retention, minimap, and settings regressions; align Lua checks between pull requests and releases.

## [0.8.1-beta.4] - 2026-11-28

- **Deletion safeguards:** Suppress SAFE TO DELETE whenever the live quest log cannot be read, even after the QuestieDB index finishes. Explain that item advice is limited until quest status is available.
- **Quest-log validation:** Reject impossible entry counts, including infinity, before scanning quest history.
- **Regression coverage:** Test temporarily unavailable quest logs and oversized entry counts without losing previously active quest records.

## [0.8.1-beta.3] - 2026-11-28

- **Quest-log reliability:** Distinguish unreadable or partial quest logs from genuinely empty logs so active quests are not incorrectly marked abandoned. Prevent completed-quest imports from overwriting active status while the log is unreliable.
- **Minimap placement:** Reject invalid, infinite, and out-of-range saved offsets and restore a usable minimap-rim position.
- **Test consistency:** Use the same Lua syntax and mock-test runner for pull requests and tagged release builds.
- **Regression coverage:** Exercise partial quest logs, completion imports, and corrupted minimap positions.

## [0.8.1-beta.2] - 2026-11-28

- **Settings labels:** Simplify control text and descriptions for automatic saving, bag/bank counts, turn-in locations, and coordinates.
- **Reload UI layout:** Center the contextual reload hint above its button and shorten EllesmereUI guidance while retaining the disabled-state safeguard and /reload alternative.
- **Saved settings:** Remove the obsolete faction-filter preference. Update documentation for the five-option UI and cached-bank behavior.
- **Regression coverage:** Read the tested version from TOC metadata and verify labels, help text, layout, and legacy preference migration.

## [0.8.1-beta.1] - 2026-11-28

- **Automatic faction filtering:** Hide quest associations explicitly restricted to the opposing faction. Preserve neutral, unknown-restriction, and currently accepted quests.
- **Options panel:** Remove the faction-filter checkbox and its unused section.
- **Upgrade compatibility:** Ignore obsolete saved faction-filter overrides that could otherwise restore misleading opposing-faction recommendations.
- **Regression coverage:** Check both factions, neutral quests, high-bit race masks, accepted-quest overrides, and the remaining five settings controls.

## [0.8] - 2026-11-28

- **Bank snapshots:** Store per-character bank quantities across closure, /reload, and relog. Distinguish live bank counts from cached values, show the last-checked time, and label combined cached totals as estimates.
- **Saved-data validation:** Encode snapshots in Base64 and validate stored records with a noncryptographic checksum. Cached bank data remains informational and never counts toward carried quest progress.
- **Startup and performance:** Isolate optional bank and indexing failures from tooltip/minimap startup. Refresh live bank data on changes instead of rescanning and re-encoding on every hover.
- **Quest guidance:** Refine NEEDED, KEEP, and SAFE TO DELETE recommendations, introduce muted-teal KEEP styling, and improve grouped turn-in and closest-location details where coordinates are comparable.
- **UI compatibility:** Preserve independent Shift-pinned panels, external UI identifier ownership, the Reload UI control, and QuestieDB status with optional TomTom details.
- **Validation:** Verify bank deposits and withdrawals, closure, reload/relog persistence, dependency states, tooltip interaction, settings, and related automated regressions.

## [0.8-beta.10] - 2026-11-27

- **Reload UI control:** Add a Reload UI button beside Reset defaults. Use WoW's native reload function on the stock UI; disable QITF's duplicate button when EllesmereUI handles reload guidance.
- **Regression coverage:** Verify enabled/disabled transitions, external UI delegation, and retained inventory and tooltip behavior.

## [0.8-beta.9] - 2026-11-27

- **Bank performance:** Cache verified live bank quantities in memory and refresh them on bank changes, with a bounded fallback for clients whose bank events are unreliable.
- **Data integrity:** Preserve verified snapshots through incomplete bank loads and invalidate stale live counts when the bank reopens. Harden malformed quest history and SavedVariables data.
- **Regression coverage:** Exercise unsupported bank events, deposits, withdrawals, multiple stacks, character isolation, reload persistence, and corrupted snapshots.

## [0.8-beta.8] - 2026-11-27

- **Forever compatibility:** Guard optional bank-event registration so unsupported events cannot interrupt addon initialization.
- **Startup resilience:** Initialize minimap and tooltip functionality independently of optional bank caching and quest indexing.
- **Regression coverage:** Simulate unsupported bank events and verify that the minimap still initializes.

## [0.8-beta.7] - 2026-11-27

- **Persistent bank counts:** Save the last verified per-character bank snapshot across bank closure, /reload, and relog. Display a last-checked timestamp and distinguish cached from live values.
- **Snapshot integrity:** Store validated Base64-encoded data with a noncryptographic checksum to detect accidental damage and discourage casual edits.
- **Quest progress:** Keep banked items separate from carried quantities and refresh stored totals after bank deposits or withdrawals.

## [0.8-beta.6] - 2026-11-27

- **TomTom availability:** Check addon enablement for the current character rather than relying solely on all-character status.
- **Status reporting:** Show Unavailable when enablement cannot be verified; reserve Not loaded for an enabled addon with no running API.
- **Regression coverage:** Test per-character and global enablement, missing status metadata, and legacy API argument ordering without affecting required QuestieDB readiness.

## [0.8-beta.5] - 2026-11-27

- **Dependency indicator:** Keep one QuestieDB readiness light. Its tooltip distinguishes required QuestieDB from optional TomTom without adding extra controls.
- **Optional navigation status:** Distinguish available, disabled, missing, unloaded, and inactive TomTom states. Explain that ordinary turn-in locations remain available without navigation integration.
- **Regression coverage:** Verify optional-addon states without changing QuestieDB readiness reporting.

## [0.8-beta.4] - 2026-11-27

- **KEEP recommendations:** Use muted-teal styling and explicit keep-for-later wording to distinguish retention advice from quest-name and third-party tooltip colors.
- **Grouped turn-in hover:** Anchor destination hover targets to grouped quest-title rows rather than optional closest-city lines.
- **Regression coverage:** Verify wrapped closest-location details, grouped faction quests, and the complete set of destination entries.

## [0.8-beta.3] - 2026-11-27

- **Compact recommendations:** Show one NEEDED or KEEP recommendation before associated quests rather than repeating equivalent status lines.
- **Quest context:** Retain READY TO TURN IN, repeatable grouping, quest-starter states, and qualifications for SAFE TO DELETE and REVIEW.
- **Regression coverage:** Check concise labels, grouping, displayed quests, optional IDs, ready-to-turn-in status, and quantity progress.

## [0.8-beta.2] - 2026-11-27

- **Nearest turn-in hints:** Rank verified finishers on the player's current continent without allowing distant destinations to suppress useful local information.
- **Location safeguards:** Suppress nearest hints when spawn coordinates are missing or incomparable; label eligible guidance Closest (continent).
- **Navigation compatibility:** Read QuestieDB and HereBeDragons/C_Map location data without creating, modifying, or removing TomTom or RestedXP waypoints.
- **Regression coverage:** Test cross-continent quests, missing local finishers, unknown coordinates, and coexistence with other navigation addons.

## [0.8-beta.1] - 2026-11-27

- **Quest quantities:** Count carried items, never banked stacks, toward Have/Need quest progress.
- **Inventory display:** Show open-bank quantities separately and mark closed-bank values as not checked rather than assuming zero.
- **Quest relationships:** Handle native quest-item metadata without quest IDs conservatively; unknown relationships do not create speculative associations or deletion advice.
- **Turn-in navigation:** Correct C_Map return handling and remove reliance on an unused TomTom method. Show closest-finishers only when world coordinates can be reliably compared.
- **Regression coverage:** Add inventory and navigation cases while retaining Shift-pinning, grouping, ID ownership, quest history, and retention behavior.

## [0.7] - 2026-11-18

- **Quest turn-in locations:** Show verified QuestieDB NPC/object finishers and zones for items associated with one or two quests. For three or more, expose complete destination details in a quest-row hover bubble.
- **Shift-pinned panel:** Hold Shift while hovering to open a separate interactive panel; release Shift to close it. Preserve quest-row destination popups and wrap long NPC/zone names.
- **Optional location details:** Offer turn-in coordinates (off by default) and read-only closest-finisher hints when compatible position data is available. Never create or modify waypoints.
- **Show IDs:** Provide one optional ID setting on stock Forever. Defer ID presentation to EllesmereUI when its handler is detected; do not edit shared tooltip font strings.
- **Tooltip organization:** Compact faction donation quests, group repeatable and low-level entries, and introduce weathered-copper and soft-lavender headings.
- **Code organization:** Split the addon into Core, UI, TurnIns, and Tooltips modules with protected tooltip callbacks and automated regression/release checks.

## [0.7-beta.11] - 2026-11-18

- **Tooltip safety:** Keep item and spell ID additions inside protected callbacks so unusual tooltip frames cannot propagate errors. Report the first failure without flooding chat.
- **Version checks:** Require a version increase when any loaded modular Lua file changes.
- **Regression coverage:** Simulate tooltip write failures and verify safe handling without repeated error reports.

## [0.7-beta.10] - 2026-11-18

- **Stock Show IDs:** Extend the existing setting to ordinary item and spell IDs through typed tooltip callbacks, including items without quest associations. Deduplicate rows across repeated callbacks.
- **Custom UI integration:** Defer item and spell ID presentation to EllesmereUI when it supplies its own handler; label the QITF setting Handled by UI.
- **Tooltip colors:** Use weathered copper (#C88B73) for the QITF heading and soft lavender (#BD9CDE) for REPEATABLE QUESTS.
- **Regression coverage:** Check ordinary item/spell IDs, repeated callbacks, external UI handoff, default settings, and native-text safety.

## [0.7-beta.9] - 2026-11-18

- **Native tooltip ownership:** Remove external ID interception and stop changing other addons' ItemID, IconID, and SpellID rows or native font-string dimensions and opacity, addressing clipped Hearthstone/spell text.
- **EllesmereUI support:** Detect its exposed ID handler, suppress only QITF-authored IDs, and disable the duplicate QITF setting while retaining its saved value for the stock UI.
- **Regression coverage:** Verify preserved tooltip text and row heights, UI handoff, settings persistence, and independent Shift-pinning.

## [0.7-beta.8] - 2026-11-18

- **Forever checkbox values:** Accept both 1/nil and true/false checkbox states; persist booleans while reading legacy numeric settings.
- **Pinned ID visibility:** Respect Show IDs in Shift-pinned snapshots even when the option changes after capture. Preserve status text and quest-row hit targets.
- **Pinned styling:** Rename SHIFT PINNED to Pinned and add an aged-gold outline matching the options panel.
- **Regression coverage:** Check checkbox formats, ID toggles, captured snapshots, grouped quest hover, and border rendering.

## [0.7-beta.7] - 2026-11-18

- **Tooltip ID rows:** Collapse recognized technical ID rows added to standard tooltips, restoring original heights when cleared, hidden, or reused. Remove the recurring ID-hide timer.
- **Tooltip lifecycle:** Leave visibility under the control of WoW or the active inventory UI rather than forcing native tooltips to show.
- **Independent pin:** Replace the secondary GameTooltip with a QITF-owned interactive frame and mouse-transparent turn-in bubble.
- **Regression coverage:** Test ID-row compaction, Hearthstone text after reuse, native tooltip ownership, pinned frame type, and hover interaction.

## [0.7-beta.6] - 2026-11-18

- **Pinned placement:** Position Shift-pinned information beside the source tooltip, with screen clamping and a centered fallback near screen edges.
- **Pinned interaction:** Keep the information panel interactive and the destination bubble mouse-transparent.
- **Tooltip spacing:** Remove an extra blank separator from standard and pinned QITF information.
- **Pin diagnostics:** Preserve capture, positioning, and release details in /qit pin and report actual captures rather than unsuccessful polling attempts.
- **Regression coverage:** Check placement, mouse behavior, and pin diagnostics.

## [0.7-beta.5] - 2026-11-18

- **Show IDs options:** Consolidate three identifier preferences into one Show IDs setting for QITF-generated IDs and recognized native technical rows.
- **Tooltip compatibility:** Preserve shared font-string content and restore original opacity when tooltips are reused, with Hearthstone-specific regression coverage.
- **Shift-pinned information:** Copy only QITF-authored quest lines into an independent panel with interactive quest rows; move Shift monitoring out of the bootstrap.
- **Options layout:** Organize faction, IDs, tooltip presentation, and turn-in settings; remove the redundant future-status toggle.

## [0.7-beta.4] - 2026-11-17

- **Modular architecture:** Split the main addon into ordered Core, UI, TurnIns, and Tooltips modules. Keep the main Lua file focused on initialization and events.
- **Shared API:** Expose cross-module operations through the owned addon namespace while separating history, quest advice, locations, tooltip rendering, and UI presentation.
- **Load-order validation:** Load modules in TOC order during mock tests; validate Lua syntax and packaged module paths.
- **Shift diagnostics:** Add /qit pin to report modifier state, selected item, capture attempts, and last result.
- **Stock UI layout:** Preserve native tooltip widths without forcing global overrides.

## [0.7-beta.3] - 2026-11-17

- **Shift-pinning reliability:** Use an independent controller to capture item information when Shift is held, including when a bag UI does not run tooltip OnUpdate callbacks. Release pinned information when Shift is lifted.
- **Long location names:** Wrap lengthy NPC and zone names at their separator to prevent truncation.
- **Pinned feedback:** Add a subdued SHIFT PINNED indicator to the separate QITF panel.

## [0.7-beta.2] - 2026-11-17

- **Shift-pinned context:** Hold Shift over a quest item to preserve that item's QITF details while moving across bag slots or quest text. Release Shift to close it.
- **Optional closest turn-in:** Use compatible TomTom and geographic data for read-only NPC/city hints on grouped faction donation quests, limited to comparable known spawn locations on the current continent.
- **Turn-in compatibility:** Preserve ordinary NPC/zone text, quest grouping, and optional coordinates when navigation integration is unavailable.

## [0.7-beta.1] - 2026-11-17

- **Quest-finish locations:** Show QuestieDB NPC/object finishers and zones for items linked to one or two quests. Use a quest-row hover bubble for items linked to three or more quests.
- **Optional coordinates:** Add a separate coordinate setting (off by default), with NPC/zone details enabled by default.
- **Faction donations:** Keep compact counted quest rows while retaining every distinct finisher in the destination popup.
- **Tooltip safety:** Omit unknown locations and avoid adding waypoints or quest-tracking actions.

## [0.6] - 2026-11-14

- **Item guidance:** Emphasize KEEP, NEEDED, and SAFE TO DELETE recommendations while presenting explanations in a quieter ivory tone.
- **Seasonal quests:** Label known holiday categories in QuestieDB Forever with an orange SEASONAL QUEST heading; retain repeatable grouping without implying an event is currently active.
- **Quest difficulty:** Color quest names with the Forever client's native difficulty-color API, falling back to neutral when unavailable.
- **Faction styling:** Apply subdued Horde crimson or Alliance blue-violet headings with a parchment fallback, without changing quest-filtering rules.

## [0.5] - 2026-11-12

- **Tooltip IDs:** Add an optional setting to hide extra ItemID and IconID rows supplied by other addons, disabled by default.
- **Options help:** Add hover descriptions for settings.
- **Settings styling:** Introduce a charcoal-and-gold options panel with standard WoW controls for UI compatibility.
- **QuestieDB indicator:** Display a green/red dependency status light with hover diagnostics.
- **Window placement:** Save the dragged options-panel position and restore its centered default on reset.
- **Minimap button:** Align the badge with the minimap rim, support different minimap sizes, and preserve its position across /reload and relog.
- **Forever branding:** Add a stamped quest-book AddOns icon and a gold QIT/FOREVER minimap badge with matching tooltip heading.

## [0.4] - 2026-11-12

- **Settings version:** Display the addon version beside the settings title, reading TOC metadata through modern or legacy APIs.
- **Addon icons:** Replace the default AddOns-list icon with a custom quest book and reuse a compact variant for the draggable minimap button.
- **Quest grouping:** Group repeatable and low-level quests under distinct headings while retaining useful status, IDs, and counts.
- **Faction turn-ins:** Group matching city cloth donations under FACTION TURN-INS, combine identical quest title/level/status rows into counted entries, and retain every quest ID when enabled.

## [0.3] - 2026-11-11

- **Forever branding:** Rename the visible addon to Quest Item Tracker Forever in the AddOns list, settings panel, minimap tooltip, and item tooltip header without changing saved-variable keys or addon paths.
- **Index warm-up:** Reuse the active quest map when matching item relationships before QuestieDB indexing completes.
- **Completed-quest caching:** Cache completed quest IDs when per-quest completion APIs are unavailable and invalidate the cache on quest-log changes.
- **Objective matching:** Require exact objective item names to avoid false matches between similarly named items.
- **Native quest metadata:** Merge matches from all active quests sharing an inventory item instead of stopping at the first association.
- **Repeatable quests:** Validate numeric quest-frequency flags and preserve QuestieDB repeatable metadata.
- **Code cleanup:** Remove unused helpers and empty bag/bank event handlers.
- **Regression coverage:** Add mocked Forever tests for early lookup, multiple quest associations, matching collisions, completed-state caching, repeatables, and branding.

## [0.2] - 2026-11-11

- **Faction filtering:** Add faction-aware quest filtering, enabled by default, with an option to show both factions.
- **Quest associations:** Detect supplied items, quest starters, spell-use items, and other QuestieDB item relationships beyond collection objectives.
- **Repeatable and uncertain uses:** Support QuestieDB repeatables and label uncertain event-linked items for REVIEW rather than assuming a requirement.
- **Reward provenance:** Show source quests for miscellaneous/quest-category rewards, including Bloody Map from Open the Maw, without treating rewards as required items.
- **Quest-data corrections:** Improve matching for Crate of Ghost Magnets and other items provided by active quests.
- **Retention decisions:** Apply faction filtering to both quest listings and KEEP / SAFE TO DELETE advice.
- **Test and packaging checks:** Add automated Lua checks and an installable test ZIP to the GitHub workflow.

## [0.1] - 2026-11-11

- **Initial release:** Track active and completed quests with character-specific history.
- **Quest-item tooltips:** Use QuestieDB to show matching quests, levels, item counts, and NEEDED / KEEP / SAFE TO DELETE guidance.
- **Inventory counts:** Show carried quantities and open personal-bank counts.
- **UI compatibility:** Support custom inventory tooltips, a draggable minimap settings button, and configurable tooltip details.
- **Quest labels:** Show compact future-quest status and preserve GREY QUEST markers.
- **Dependencies:** Require QuestieDB without requiring the full Questie addon.
