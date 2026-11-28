# Changelog

All notable changes to **Quest Item Tracker Forever (QIT)** are recorded **in this single file**, newest release first.

**Maintenance rule:** On every new release, add a section to **this existing `CHANGELOG.md`**. Do not create `CHANGELOG-vX.md`, `RELEASE_NOTES-vX.md`, `vX.md`, or per-version Markdown files. Keep `README.md` focused on what the addon does and how to use it. Every merged addon-code or `.toc` update must advance the `QuestItemTracker/QuestItemTracker.toc` version and add its notes to this same changelog. Pure documentation/build workflow PRs do not require a version bump. A versioned merge into `main` automatically publishes the tested ZIP and notes to GitHub and CurseForge after CI passes (using the configured CurseForge credentials).

## [0.8.2-beta.1] - 2026-11-28

- **Real QuestieDB integration:** Load a pinned real Forever QuestieDB source database using its own offline client emulator, build QITF's complete item index, verify every item-to-quest association against the corrected data and exercise ALL quest-associated real item relationships across simulated quest states, and verify both Horde and Alliance faction masks using real Forever records. Runs in CI alongside the existing 3-pass mocks and mutation tests.

- **QuestieDB schema accuracy:** The third item-objective field is an icon ID, not a quantity. Stop treating icons or source/spell items as proof of needed counts; show Have/Need only when a real active quest objective gives a verified required quantity.
- **Quest history safety:** Non-header quest-log entries with invalid or missing IDs make the log unreliable, avoiding false reconciliation and deletion advice.
- **Carried quantities:** Missing or invalid bag stack metadata no longer silently becomes a stack of one. Mark carrying unavailable; omit combined estimates and show unknown quest progress until item data recovers. Preserve verified bank values separately.
- **Turn-in detail access:** Even one quest with multiple finishers now exposes omitted locations in the existing hover and Shift-pinned details while keeping the normal tooltip compact.
- **Active objective formats:** Recognize either "Item: 3/8" or "3/8 Item" while requiring an exact item name, never a substring of a similarly named reagent.
- **Hardening:** Reject nonsensical or infinite container slot counts and failed per-slot bag/bank API calls rather than treating them as empty slots; preserve the last verified bank snapshot.
- **Visual symmetry:** Give the secondary turn-in detail bubble a thin 1px aged-gold rim matching the 2px Shift-pinned panel, without changing hover, positioning, or available information.
- **Tests:** Exercise real-looking QuestieDB icon IDs, malformed live objectives and quest rows, temporary metadata failures, bank recovery, single-quest multi-destination details, and full existing mock/regression suites; verify border color/weight and repeat randomized runs with mutation canaries.
- **Development only:** This is an unreleased beta. Do not merge or publish without separate approval.

## [0.8.1] - 2026-11-28

- **Stable release:** Promote the tested v0.8.1-beta refinement with no additional gameplay features.
- **More accurate quest-item advice:** Filter explicitly opposing-faction quest associations automatically while preserving accepted and neutral quests. Never advise **SAFE TO DELETE** when the live quest log is unavailable; retain active quest history through malformed or incomplete log scans.
- **Focused settings:** Keep five simple options and clearer checkbox labels. Remove the redundant "Changes apply on next hover" footer while preserving contextual Reload UI guidance when another UI owns that action.
- **Data and UI safeguards:** Validate saved minimap coordinates, migrate the obsolete faction filter setting, preserve bank-count reporting and Shift-pinned tooltip behavior.
- **Validation:** Extend quest history, item retention, minimap and settings regression coverage; use the same Lua test runner for pull requests and release builds.

## [0.8.1-beta.4] - 2026-11-28

- **Conservative item advice:** Do not show **SAFE TO DELETE** when the live quest log cannot be read, even if the QuestieDB index is finished. Explain that advice is limited until current quest status is available.
- **Defensive log bounds:** Reject impossible quest-log entry counts (including infinity), preventing corrupted API results from causing unbounded quest-log scans.
- **Regression checks:** Verify temporary quest-log unavailability suppresses deletion recommendations and oversized entry counts preserve saved active quest state.
- **Development only:** Extends the audit fixes in beta.3; no stable merge or publication until approved.

## [0.8.1-beta.3] - 2026-11-28

- **Quest-log safety:** An absent, malformed, or partially readable active quest log no longer gets mistaken for an empty log and incorrectly marks previously active quests as abandoned. A completed-ID import cannot overwrite saved active status while the current log is unreliable; valid snapshots still reconcile missing quests.
- **Minimap integrity:** Reject invalid, infinite or out-of-range legacy saved minimap offsets, preserving a finite rim position.
- **CI parity:** PRs and tagged releases now share one Lua syntax and mock-test runner so a manually tagged release cannot silently skip coverage added for bank, startup, tooltip, UI, or history regressions.
- **Audit regression tests:** Exercise valid versus unavailable/partial quest-log data, delayed completion imports, and corrupted minimap position values.
- **Development only:** Draft refinement based on v0.8; no stable release or CurseForge upload without explicit approval.

## [0.8.1-beta.2] - 2026-11-28

- **Settings polish:** Shorten the subtitle and control labels to "Changes save automatically", "Show bag and bank counts", "Show turn-in locations", and "Show coordinates". Clarify hover descriptions without adding new controls.
- **Footer alignment:** Center the contextual reload hint above its own button and abbreviate the EllesmereUI delegation message; keep the disabled-state safeguard and /reload alternative.
- **Cruft cleanup:** Remove the obsolete faction-toggle preference during SavedVariables initialization, update both READMEs to match the current five-option UI and cached-bank behavior, and remove outdated version-specific documentation headings.
- **Regression coverage:** Make the options-version mock derive from TOC metadata instead of a stale hardcoded beta; check new labels, help, footer anchor, and legacy faction-setting migration.
- **Development only:** Builds on v0.8.1-beta.1. No stable release or CurseForge upload until approved.

## [0.8.1-beta.1] - 2026-11-28

- **Automatic faction relevance:** Hide quests explicitly restricted to the opposing Horde/Alliance faction without a user setting. Keep neutral and unknown-restriction quests visible, and preserve currently accepted quests when QuestieDB data disagrees.
- **Simpler options panel:** Remove the redundant faction checkbox and its now-empty heading; close up the remaining settings layout without adding new controls.
- **Upgrade safety:** Ignore an old saved `filterByFaction = false` preference so players cannot accidentally restore misleading opposing-faction KEEP recommendations.
- **Regression checks:** Confirm cross-faction filtering and retention remain correct, neutral and high-bit-race-mask quests work, old saved preferences are ignored, and the five remaining settings controls retain their behavior.
- **Development only:** Based on v0.8 stable. No public v0.8.1 release until in-game confirmation and separate approval.

## [0.8] - 2026-11-28

- **Stable v0.8:** Promote the in-game-tested v0.8-beta.10 refactor, with no additional gameplay changes.
- **Persistent bank quantities:** Keep carried quest progress separate from live personal-bank counts. Save per-character bank snapshots across bank closure, UI reload, and relog; identify offline bank values as **cached** with a last-checked time and label combined totals as estimates.
- **Saved-data safeguards:** Encode snapshots using Base64, validate stored records and verify a checksum to discourage casual edits or accidental corruption. Cached counts are informational, not proof of ownership.
- **Startup and performance:** Tolerate unsupported bank events and malformed saved data without preventing core tooltip/minimap initialization; refresh bank data on changes instead of rescanning on every hover.
- **Clearer quest guidance:** Refined NEEDED / KEEP / SAFE TO DELETE decisions, muted-teal KEEP styling, and correct grouped quest-row hover and turn-in destination details. Preserve safe, read-only closest turn-in hints where coordinates are comparable.
- **UI compatibility:** Keep independent Shift-pinned panels, stock-versus-custom UI identifier ownership, a Reload UI settings button, and a single required-QuestieDB status indicator with optional TomTom details on hover.
- **Verification:** In-game checks covered bank deposits/withdrawals, close/reopen, /reload and relog persistence, dependency diagnostics, tooltips, and UI settings. Automated regression coverage includes startup compatibility, bank integrity, item counts, turn-in navigation and Reload UI behavior.

## [0.8-beta.10] - 2026-11-27

- **Reload UI option:** Add a Reload UI button beside Reset defaults. On the stock interface, it invokes WoW's native ReloadUI function; with the recognized EllesmereUI handler, QITF greys out the duplicate control and explains that /reload remains available.
- **Regression coverage:** Verify enable/disable transitions and that the button cannot trigger a reload while delegated to the external UI. Preserve the validated beta.9 inventory and tooltip behavior.
- **Release control:** Development beta only. No main merge, GitHub release, or CurseForge publication without explicit approval.

## [0.8-beta.9] - 2026-11-27

- **Final audit:** Avoid rescanning and re-encoding bank contents on every tooltip hover. Cache live counts in memory, refresh on bank changes, and use a bounded fallback refresh for clients with unreliable bank events.
- **Startup and data safety:** Harden malformed history and SavedVariables records, preserve verified snapshots during incomplete bank loads, and invalidate stale live counts when a bank reopens.
- **Regression coverage:** Recheck startup with unsupported bank events, bank deposits/withdrawals, multiple stacks, reload persistence, character isolation, and malformed or corrupted snapshots.

## [0.8-beta.8] - 2026-11-27

- **Compatibility hotfix:** Guard optional bank event registrations so unsupported WoW Forever events cannot stop QITF's bootstrap from loading.
- **Safer startup:** Initialize the visible minimap and tooltip features independently so optional bank cache and quest-index failures do not hide the addon.
- **Regression tests:** Simulate unsupported bank events and verify that the minimap still initializes.

## [0.8-beta.7] - 2026-11-27

- **Persistent bank snapshot:** Remember the last verified bank quantities across bank closure, /reload, and relog. Show the time last scanned and clearly distinguish cached quantities from live bank data.
- **Obfuscation and integrity:** Store a per-character Base64-encoded snapshot with validation and a noncryptographic checksum to deter casual SavedVariables edits. Cached quantities are informational, not proof of ownership.
- **Quest accuracy:** Never count cached bank items toward carried quest progress; refresh stored quantities after bank deposits and withdrawals.

## [0.8-beta.6] - 2026-11-27

- **Accurate optional TomTom status:** Check enablement for the current character before relying on WoW's all-character status. The global "some characters" state no longer masks a disabled addon as merely "Not loaded".
- **Conservative fallback:** Report "Unavailable" if addon enablement cannot be verified; reserve "Not loaded" for a confirmed enabled addon without a running API.
- **Regression cases:** Simulate different per-character and all-character addon states, missing reason metadata, and the legacy GetAddOnEnableState argument order. Keep required QuestieDB readiness separate and unchanged.

## [0.8-beta.5] - 2026-11-27

- **Single status light, richer hover:** Keep the existing green/red QuestieDB readiness indicator. Its hover now distinguishes required QuestieDB from optional TomTom, without adding lights, settings, or permanent labels.
- **Optional navigation diagnostics:** Report TomTom as available, disabled, not installed, not loaded, or not active based on addon metadata and the API QITF actually uses. Explain that missing optional navigation does not affect normal turn-in locations and that closest hints require comparable known coordinates.
- **Regression tests:** Exercise optional-addon states and ensure the light remains green when QuestieDB is working; preserve red/error behavior when QuestieDB is unavailable.

## [0.8-beta.4] - 2026-11-27

- **Readable KEEP guidance:** Use muted teal for KEEP recommendations and explicit keep-for-next-time status to distinguish item decisions from golden quest names and third-party tooltip text.
- **Correct grouped turn-in hover:** Anchor native and Shift-pinned hover targets to the grouped quest title row (including "(5 quests)"), not an optional closest-location/city line inserted afterward.
- **Regression coverage:** Exercise the real failure case with a wrapped "Closest (continent)" destination below five grouped quests; confirm hovering the quest name reveals every finisher while hovering the city does not. Preserve existing quest matching, navigation, and tooltip behavior.

## [0.8-beta.3] - 2026-11-27

- **Simplified quest-item decisions:** Display one concise **NEEDED** or **KEEP** recommendation, then the associated quests, instead of repeating "a current quest uses this item" and "NEEDED NOW".
- **Retained distinct context:** Keep **READY TO TURN IN**, repeatable grouping, item-starter states, and explanatory qualifications for **SAFE TO DELETE** and **REVIEW**.
- **Unchanged matching logic:** QuestieDB associations, completed history, item retention, inventory quantities, TomTom navigation, and independent Shift-pinned panels are unaffected.
- **Regression coverage:** Check concise labels, repeatable grouping, displayed quests, optional quest IDs, ready-to-turn-in status, and quantity progress.

## [0.8-beta.2] - 2026-11-27

- **Current-continent turn-in hint:** Only rank verified quest finishers on the player's current continent; completely resolved destinations on other continents no longer suppress useful local guidance.
- **Conservative incomplete-data handling:** Missing or invalid spawn coordinates still suppress a potentially misleading nearest hint. The tooltip explicitly labels the result **Closest (continent)**.
- **Navigation coexistence:** QITF uses read-only QuestieDB and HereBeDragons/C_Map data; no TomTom or RestedXP waypoint state is read, created, overwritten, or removed.
- **Regression tests:** Cover cross-continent faction turn-ins, no-local-finisher results, unknown coordinates, and simultaneous navigation-addon presence.

## [0.8-beta.1] - 2026-11-27

- **Quest quantity accuracy:** Per-quest Have/Need progress now counts carried items only; banked stacks never count as carried quest progress.
- **Inventory visibility:** Show the personal bank separately when open, and identify closed-bank quantities as not checked rather than zero. Preserve the compact default tooltip.
- **QuestieDB and live-client safety:** Cover quest-item metadata without a native quest ID; unknown relationships do not produce invented associations or destructive recommendations.
- **Read-only turn-in navigation:** Fix C_Map return-value handling and remove dependence on an unused TomTom API method. Only display a closest finisher when all candidates have comparable world coordinates on the same instance. No waypoint creation or mutation.
- **Regression coverage:** Add inventory and navigation tests while retaining existing Shift pin, quest-grouping, ID ownership, history and retention behavior. This is a development beta, not a stable release.

## [0.7] - 2026-11-18

- **Quest turn-in guidance:** Show known QuestieDB finisher NPCs/objects and zones beneath quest items linked to one or two quests. For items with three or more matching quests, hover a quest row to see its destinations in a separate bubble without overcrowding the item tooltip. Unknown destinations are omitted rather than guessed.
- **Shift-pinned information:** Hold Shift over a quest item to open a separate, interactive **Pinned** panel beside the original tooltip; release Shift to close it. Its quest-row hover bubbles retain their own destinations. Long NPC and zone names wrap without forcing changes to the native tooltip's width.
- **Optional coordinates and navigation:** Known turn-in coordinates can be enabled in settings (off by default). A compatible TomTom position API may provide an optional read-only **Closest** NPC/city hint for grouped faction turn-ins, only where known locations are comparable. QITF never creates or changes waypoints.
- **Simple Show IDs control:** On the stock WoW Forever UI, one opt-in setting adds item and spell IDs to tooltips and QITF quest IDs to relevant quest descriptions. When EllesmereUI's ID handler is detected, QITF leaves ID presentation to that UI and greys out its own toggle with **Handled by UI**. QITF never rewrites, hides or resizes shared tooltip text.
- **Refined layout:** Preserve distinct destinations when compacting matching faction donation quests; group repeatable and low-level quests without repeating status clutter. Use a weathered-copper QITF heading and soft-lavender repeatable heading alongside existing native quest difficulty and faction colors.
- **Compatibility and maintainability:** Refactor the addon into load-ordered Core, UI, TurnIns and Tooltips modules. Add error protection for unusual tooltip frames, maintain automated regression coverage and versioned release checks. Existing quest matching, faction filtering, item retention safeguards, inventory counts and character-specific history remain intact.

## [0.7-beta.11] - 2026-11-18

- **Release-candidate safety review:** Keep ordinary item and spell ID appends inside the existing protected tooltip callback boundary, so errors from forbidden/unusual tooltip frames do not escape into the client. The first error is reported once rather than repeated on every hover.
- **CI release gate:** Require a version increase when any modular addon Lua file changes, not just the bootstrap Lua and .toc. This closes a gap where future source edits could merge without advancing the version.
- **Regression tests:** Simulate native AddLine rejecting item and spell tooltip writes; assert both callbacks remain safe and errors are reported once.
- **No visual/behavior changes intended:** Preserve beta.10's tested stock ID switch, custom UI handoff, copper/lavender palette, independent Shift pin, and native font ownership.
- **Release guard:** Draft branch only, no merge or publish without explicit approval.

## [0.7-beta.10] - 2026-11-18

- **Stock Forever Show IDs:** The existing Show IDs setting now also adds ordinary item IDs and spell IDs through standard typed tooltip callbacks, including items with no QITF quest associations. QITF retains its own quest IDs, uses no native font rewriting, and deduplicates rows on repeated tooltip callbacks.
- **Custom UI ownership unchanged:** When EllesmereUI provides its own ID controls, QITF leaves all item/spell ID rendering to the UI and shows "Handled by UI" on the disabled option.
- **Distinct tooltip palette:** QITF's section heading uses weathered copper (#C88B73), and REPEATABLE QUESTS uses soft lavender (#BD9CDE). No changes to item rarity/type, bag counts, quest difficulty, action status or UI border colors.
- **Regression tests:** Check ordinary item/spell ID visibility, duplicated typed callbacks, provider handoff, reset defaults, and native-text safety.
- **Still a draft:** No main merge or release without stock and custom Forever client verification.

## [0.7-beta.9] - 2026-11-18

- **Stop modifying shared tooltip fonts:** Remove QITF's external ID interception entirely. QITF no longer clears another addon's `ItemID`, `IconID`, or `SpellID` rows or alters native tooltip FontString text, height, width or alpha. This addresses the source of clipped/truncated Hearthstone and spell tooltips and remaining ID gaps; verify the actual in-game result before claiming a fix.
- **Let a UI own its own identifiers:** Recognize EllesmereUI's publicly exposed ID-handling capability. When detected, QITF suppresses only its **own** item/quest ID additions, greys out `Show IDs` in QITF options, and labels it `Handled by UI`. The external UI continues to control all ID visibility; the user's QITF preference remains saved for stock WoW.
- **Stock WoW compatibility:** Without a known external ID provider, QITF's Show IDs option still controls the item and quest IDs added by QITF itself. No third-party font strings are touched.
- **Regression harness:** Simulate reused native FontStrings and assert that ordinary Hearthstone/SpellID text and line heights are untouched. Verify provider on/off handoff, disabled UI option, saved settings and that Shift pin remains independent.
- **Safety:** Draft beta only. Game-client validation still required; do not merge to main or publish.

## [0.7-beta.8] - 2026-11-18

- **Forever Show IDs fix:** Checkbox handling accepts both 1/nil and true/false return values, persisting real booleans; legacy numeric settings are read safely.
- **Unified pinned IDs:** The independent pinned panel follows the same Show IDs preference, including when it uses a QITF snapshot captured before the setting changed. Mixed status/ID lines retain status text, and quest-row hit targets retain correct indices.
- **Pinned panel polish:** Rename the header from SHIFT PINNED to Pinned and add a quiet aged-gold frame border matching the QITF options style. No Blizzard-tooltip ownership changes.
- **Tests:** Exercise the WoW Forever checkbox result shape, both ID toggle states on pinned information, snapshot reuse, grouped quest-row hover and border rendering.
- **Still in draft:** Real-client verification is required for the Show IDs toggle, Hearthstone truncation, external-ID spacing and UI skin compatibility; no stable release or merge yet.

## [0.7-beta.7] - 2026-11-18

- **UI-agnostic tooltip lifecycle:** Handle recognizable ItemID, IconID, SpellID and related technical rows immediately when standard tooltip lines are appended. Collapse the full row rather than making it transparent; restore original line height on clear, hide or reuse. Remove the timer that repeatedly hid ID text.
- **No forced native tooltip Show():** Item tooltips remain owned and shown by WoW or the active inventory UI. QITF only adds its quest information when there is a matching quest use.
- **Independent pin:** Replace the second GameTooltip with a QITF-owned Frame and real interactive quest-row hit targets. The independent turn-in bubble is also an ordinary noninteractive Frame, so UI skins do not control either panel.
- **Stronger regressions:** Test ID rows added while the original tooltip is already visible, entire row compaction, normal Hearthstone text following row reuse, native Show ownership, pinned frame type and row hover behavior.
- **Scope:** QuestieDB, retention rules, faction filtering, saved history and existing settings remain unchanged. These fixes remain unverified in the actual Forever client and are not approved for merge.

## [0.7-beta.6] - 2026-11-18

- **Distinct pinned panel:** Shift-pinned QITF information appears alongside the source tooltip instead of directly covering it, with a screen-center fallback and screen clamping for difficult edges.
- **Hover interaction:** Keep the pinned information mouse-interactive and its turn-in destination bubble mouse-transparent so the two tooltips do not compete for mouse focus.
- **Compact spacing:** Remove QITF's extra blank separator line from both ordinary tooltips and pinned information.
- **Useful Shift diagnostics:** `/qit pin` retains successful capture, positioning, and release details after Shift has been released. Count only real pin captures, not hundreds of failed background polls; remove the redundant tooltip OnUpdate pin attempt.
- **Test build:** Mock checks cover positioning, mouse behavior, and diagnostics after release; actual WoW Forever validation remains required. No release or main merge.

## [0.7-beta.5] - 2026-11-18

- **One ID switch:** Consolidate three overlapping ID settings into one Show IDs toggle. It covers QITF-generated identifiers and recognized technical ID rows from the standard GameTooltip.
- **Normal item safety:** Never alter, blank, or resize Blizzard's shared tooltip font strings to hide IDs. Restore original font-string alpha when tooltips are recycled. Add Hearthstone regression coverage.
- **Shift ownership:** Copy only QITF-authored quest information to the independent pinned panel. Move the Shift watcher out of the bootstrap and allow mouse-hover over pinned quest rows.
- **Simplified settings:** Faction, IDs, tooltip presentation, and turn-in details each have an appropriate section. Remove the redundant future-status label switch.
- **Testing only:** Shift and EllesmereUI compatibility still require verification in the actual WoW Forever client. Do not merge yet.

## [0.7-beta.4] - 2026-11-17

- **Architectural cleanup:** Split the monolithic addon into ordered Core, UI, TurnIns, and Tooltips modules. The main Lua file is now a small bootstrap and event coordinator, not a feature dumping ground.
- **Shared state and functions:** Cross-module dependencies use the explicitly owned addon namespace, with one shared API for reusable operations. Keep quest history/retention logic, tooltip decoration, location decisions, and UI presentation in their respective modules.
- **Load order is tested:** Standalone mock tests load the .toc files in actual WoW order, and CI syntax checks every referenced Lua file. The release builder validates declared module files.
- **Shift investigation:** Added `/qit pin` to report Shift state, selected item, pin attempts and the last capture status. Shift remains the default; no unverified alternate modifier. Pinning still requires confirmation in the actual client before release.
- **Stable UI preserved:** No global width overrides for the stock UI. EllesmereUI-specific clipping remains a separate compatibility investigation.
- **Test build only:** `0.7-beta.4`; no merge or public release.

## [0.7-beta.3] - 2026-11-17

- **Shift pin reliability:** Move Shift-pinned information management onto an independent always-active controller; do not rely on the bag tooltip's own OnUpdate script or a pinned GameTooltip's OnUpdate. Capture immediately if Shift is already held during an item hover, and release the saved panel when Shift is lifted.
- **Readability for long NPC/zone names:** Wrap lengthy turn-in destinations at the NPC / zone boundary so a full zone like The Barrens displays on its own line rather than truncating to an ellipsis.
- **Pinned visual feedback:** Show a subdued SHIFT PINNED indicator on the separate QITF panel. Keep the core tooltip unchanged unless the player holds Shift.
- **Beta test revision:** `0.7-beta.3`; retains optional read-only navigation integration, turn-in settings, quest grouping and faction filtering.

## [0.7-beta.2] - 2026-11-17

- **Shift pins item context:** Holding Shift while hovering a quest item opens a persistent copy of QITF's information. Moving over quest text or another bag slot does not switch the pinned item; releasing Shift closes it. Row-hover bubbles on busy items still show the individual turn-in NPCs and cities.
- **Optional closest faction turn-in:** When a compatible TomTom + read-only geographic position API is available, grouped faction donation quests can show one quiet `Closest: NPC — City` line. The calculation compares known QuestieDB finisher spawn positions on the player's current continent; incomplete or incomparable locations are omitted. No waypoint is created or changed.
- **No new requirements:** Normal NPC/zone turn-in lines, grouping, and optional coordinate settings remain unchanged without navigation integration.
- **Version increment:** Next tester carries `0.7-beta.2` in the TOC, in-game menu, changelog, and test artifact.

## [0.7-beta.1] - 2026-11-17

- **Turn-in guidance (beta):** Show the known QuestieDB quest-finisher NPC/object and zone beneath a quest when the item matches one or two quests. For three or more matches, keep the main tooltip clean and expose turn-ins in a side bubble when hovering the quest row, with a Shift-hover fallback for bag UIs that dismiss the tooltip on mouse-leave. No waypoints, quest tracking, or guessed locations.
- **Optional coordinates:** Add a checkbox for one known turn-in coordinate, OFF by default. The NPC/zone detail is ON by default and can be disabled.
- **Faction quest compaction:** Retain the compact `(5 quests)` row and preserve all distinct turn-in destinations in its hover bubble, without implying they share one NPC.
- **Prerelease versioning:** Display `0.7-beta.1` in the game and beta build name, preserving a clean upgrade path to `0.7`. This is a test build only, not a public release.

## [0.6] - 2026-11-14

- **Clearer item guidance:** Highlight the KEEP / NEEDED / SAFE TO DELETE decision while displaying its explanation in quieter, readable ivory.
- **Seasonal quest labels:** Show an orange **SEASONAL QUEST** heading for known holiday categories in QuestieDB's WoW Forever data, including Winter Veil. Seasonal repeatables retain their repeatable status, with no date or event-availability assumptions.
- **Native quest difficulty colors:** Color quest names using WoW Forever's own difficulty-color API relative to the character's level, with a neutral fallback if unavailable.
- **Faction turn-in styling:** Use subdued Horde crimson or Alliance blue-violet headings, with a neutral parchment fallback. Existing faction filtering remains enabled by default and is unchanged.
- **Same quest decisions and data source:** Keep QuestieDB as the only required data addon, without changing item-retention decisions or claiming seasonal quests are currently available.

## [0.5] - 2026-11-12

- **Cleaner item tooltips:** Optionally hide extra ItemID and IconID lines added by other addons. This is off by default; QITF's own quest and item IDs remain separate options.
- **Settings that explain themselves:** Hover over any setting for a plain-English description of what it changes.
- **A more polished look:** The settings window now uses a warm charcoal-and-gold theme, with standard WoW checkboxes and buttons for UI skin compatibility.
- **QuestieDB status at a glance:** A small green or red indicator in settings shows whether QuestieDB is ready. Hover over it to see what's working or what needs to be fixed.
- **Better positioning:** The settings window remembers where you moved it, including after a reload. Reset defaults returns it to the center.
- **Improved minimap button:** The QITF badge sits neatly on the minimap edge, follows the rim while dragging, and adapts to different minimap sizes and layouts. Fixed its position resetting after `/reload` or restarting the game.
- **Forever branding:** The AddOns-list quest-book icon includes a subtle FOREVER stamp, while the minimap has its own gold QIT / FOREVER badge and matching gold tooltip heading.

## [0.4] - 2026-11-12

### Interface polish
- Display a subtle version label immediately after the **Quest Item Tracker Forever** settings title, reading the value dynamically from the TOC via the modern or legacy addon metadata API.
- Replace the default question-mark icon in WoW's AddOns list with a custom gold-and-blue quest-book icon.
- Use the same compact icon in the draggable minimap settings button without adding version text or clutter to the minimap tooltip.
- Keep the internal addon folder, SavedVariables, slash commands, and dependency setup unchanged.
- Group repeatable and low-level (grey) quest associations under one clean heading per category instead of repeating the same status beneath each quest; retain meaningful active/completion statuses, quest IDs, and item counts.
- Place city cloth donations under a concise **FACTION TURN-INS** heading and collapse matching quest-title/level/status rows into one counted line (e.g., **5 quests**), keeping every quest ID available when IDs are enabled. Different statuses or requirements remain separate.

## [0.3] - 2026-11-11

### Changed
- Publish the tested branding and source-audit changes as **v0.3** instead of leaving them under the previous v0.2 version.
- Show **Quest Item Tracker Forever** in the game's AddOns menu, settings panel, minimap tooltip, and item tooltip header. Addon folder, saved-variable keys, slash commands, and ZIP filename remain unchanged.
- Reuse the live active quest map when looking up item relationships during database warm-up.
- Cache the completed-quest list when the client does not support per-quest completion queries, invalidating it when the quest log changes.
- Match exact objective item names rather than substrings so similarly named items cannot inherit the wrong required count.
- Always merge native metadata for *all* active quests sharing an inventory item, even after another association was already recognized.
- Treat only numeric positive quest-frequency values as repeatable, and respect QuestieDB repeatable flags for active quests.
- Eliminate unused helpers and empty bag/bank event handlers.

### Tests
- Validate all Lua syntax and mocked gameplay regressions on the tagged commit before either GitHub Release or CurseForge publishing.
- Add a persistent mocked Forever regression test for early item lookup, multi-quest native metadata, objective-name collisions, completion caching, repeatable flags, and branding.

## [0.2] - 2026-11-11

### Added
- Faction-aware quest filtering, on by default, with a minimap preference to show both factions.
- Detection for quest-giver-supplied items, quest-starting items, spell-use items, and other QuestieDB item relationships beyond ordinary collection objectives.
- QuestieDB handling for repeatable quests and cautious **REVIEW** treatment of uncertain event-linked items.
- Source-quest information for miscellaneous/quest-category rewards, including **Bloody Map** from **Open the Maw**.

### Improved
- Improved matching for **Crate of Ghost Magnets** and other items supplied for an active quest.
- Applied faction filtering to both displayed quests and item KEEP / SAFE TO DELETE decisions.
- Avoided false requirements for quest rewards and other loosely related items.
- Added automated Lua checks and an installable test ZIP artifact to the GitHub workflow.

## [0.1] - 2026-11-11

### Initial release
- Automatic active/completed quest tracking and character-specific history.
- QuestieDB-backed quest item detection, quest names, levels, item counts, and NEEDED / KEEP / SAFE TO DELETE guidance.
- Bag and open-personal-bank inventory counts.
- Tooltip compatibility for custom inventory interfaces.
- Draggable minimap settings button and customizable tooltip details.
- Compact future-quest labels, with GREY QUEST markers preserved.
- Standalone QuestieDB dependency; full Questie is not required.
