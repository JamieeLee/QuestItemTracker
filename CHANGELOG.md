# Changelog

Release history for **Quest Item Tracker Forever (QIT)**, newest first.

## [0.8.6-beta.1] - 2026-12-13

### Improvements
- Add a compact Shift-key pin cue beside grouped faction turn-ins containing five or more quests, without adding a tooltip row.

### Validation
- Add regression coverage for the subset-font glyph, inline placement, five-quest threshold, and tooltip reuse.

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
- Named contract-6 libraries are validated by the successful accessor request; no longer require the legacy RequireContract method on the modern path.
- Continue checking RequireContract(4) on pre-1.1.12 QuestieDB installations.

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
- Request QuestieDB contract 6 once by addon name when GetLibQuestieDB is available, retaining the legacy library fallback for pre-1.1.12 installations.

### Validation
- Exercise both the named-library and older compatibility paths.
