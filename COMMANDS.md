# QITF — Optional Slash Commands

**You don't need commands to use Quest Item Tracker Forever.** Install QITF and the standalone QuestieDB addon, then hover quest items to see their information. Open settings with the movable minimap book icon.

These commands exist for troubleshooting, checking recorded quest data, and advanced use. They print information in the WoW chat window; they do not sell, delete, or move items. You can also click the green/red QuestieDB status light in settings to open a panel with buttons for these tools.

## Command reference

| Command | Action |
| --- | --- |
| `/qit` | Open or close the settings panel. |
| `/qit options` | Open or close settings (same as the minimap button). |
| `/qit settings` or `/qit config` | Alternative settings commands. |
| `/qit db` or `/qit apis` | Report QuestieDB availability, item-index progress, quest/container API status, tooltip hooks, and character scope. |
| `/qit quests` | List quests currently present in the character's quest log, including relevant grey/repeatable flags. |
| `/qit completed` | List completed quests recorded for the character, including known or unavailable completion dates. |
| `/qit completed <text>` | Filter recorded completed quests by words in their titles. |
| `/qit history` | Show recorded quest events and imported completed-history summary. |
| `/qit history <text>` | Filter quest-history events by event type or quest title. |
| `/qit items` | List previously seen quest-associated item records and last-seen times. |
| `/qit scan` | Scan carried bags for item metadata flagged as quest-related by the game client. |
| `/qit pin` | Show Shift-pinning diagnostics, including capture and release state. |
| `/qit import` | Manually refresh active and completed quest records when the client exposes the necessary APIs. |

## Notes

- **Settings:** The minimap book icon does the same job as the settings commands. No command is required to configure QITF.
- **Quest history:** QITF synchronizes quest history automatically during normal play. `/qit import` is a diagnostic/manual refresh, not an installation step. Some older completed quests have no recoverable completion date.
- **Incomplete data:** If a quest, bank count, or QuestieDB response is temporarily unavailable, a diagnostic command cannot invent the missing information. QITF remains conservative in its tooltip advice.
- **Filtering:** Text filters for `completed` and `history` are optional and case-insensitive.
- **Pinning:** Normal Shift-pinning happens by holding Shift while hovering a quest item. `/qit pin` only reports diagnostic state.

For installation, tooltips, and the normal interface, see the [README](README.md). For version history, see the [changelog](CHANGELOG.md).
