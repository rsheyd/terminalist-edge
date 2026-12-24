# Terminalist Edge and upstream Terminalist

Both editions are keyboard-first Todoist clients. They share project and label browsing, search, and a persistent SQLite cache. The most visible differences are what happens when you press Enter, how tasks come back from Trash, and when updates arrive from Todoist.

This comparison covers the two development branches as of December 24, 2026. It uses [Terminalist Edge 0.7.3](https://github.com/rsheyd/terminalist-edge/tree/51a781d) and [upstream Terminalist 0.6.1](https://github.com/romaintb/terminalist/tree/83f8b8c), including changes after their latest releases. Version numbers follow separate release schedules.

## Everyday workflows

| Task | Terminalist Edge | Upstream Terminalist |
| --- | --- | --- |
| Open or complete a task | Enter opens details. Space toggles completion. From details, use `e` to edit the title or `d` to edit the description. | Enter and Space both toggle completion. |
| Act on several tasks | Mark tasks with `x`, then use Space or a due-date shortcut. Esc clears the marks. | Completion and due-date shortcuts act on the selected task. |
| Plan the day | Agenda shows saved times and suggests free hourly slots for untimed Today tasks. Suggestions stay local until you set a time with `s`. | Today and Upcoming show timed tasks alongside date-only tasks. |
| Move a task | The regular edit dialog saves the title. A project move is available as an action in an approved AI proposal. | Press `e`, then Tab to cycle through projects, including Inbox. Save to move the task. |
| Navigate long lists | Use `j` and `k` to move between tasks. The collapsed sidebar keeps a narrow Projects & Labels rail. | PageUp and PageDown scroll one screen at a time and preserve the cursor row when possible. |
| Customize the interface | Set display options and retain the sidebar layout between runs. | Configure a color theme, including the background. |
| Get AI assistance | From task details, press `m` to request an optional OpenAI proposal. Review individual actions and confirm before applying them. | Task management uses direct commands and dialogs. |

See the [Edge shortcuts](KEYBOARD_SHORTCUTS.md), [AI workflow](AI_TASK_MANAGEMENT.md), and [upstream changelog](https://github.com/romaintb/terminalist/blob/83f8b8c/CHANGELOG.md).

## Sync and local data

Both editions display cached data at startup and let you request a sync with `r`. **When sync runs and what it downloads are separate choices.**

- **Edge** syncs at startup and on request. It uses Todoist's sync token to fetch changes and commits the token with the matching cache updates. A rejected token triggers a full refresh. The configuration includes `auto_sync_interval_minutes`, but the app currently has no periodic timer. [Edge sync implementation](../src/sync/mod.rs)
- **Upstream** fetches projects, tasks, labels, and sections concurrently. It also syncs periodically, every five minutes by default. Set `auto_sync_interval_minutes` to `0` to disable the timer. [Upstream sync settings](https://github.com/romaintb/terminalist/blob/83f8b8c/docs/CONFIGURATION.md)

**Trash is local to Edge.** Edge deletes the task in Todoist first, then keeps a local record for up to 30 days. Press `d` in Trash to create a new Todoist task from that record. The new task has a different ID, and the original comments and some relationships can be lost. Emptying Trash removes only local records. Upstream has no equivalent recovery view. [Edge deletion and restoration](../src/sync/tasks.rs)

**Back up the data directory before switching editions.** Both use the `terminalist` binary name and can open the same database. Edge migrates older cache columns in place. Upstream rebuilds cached tables when the schema version changes, which can erase local Trash records. A fresh sync cannot recover those records from Todoist. See [Edge privacy and data handling](../PRIVACY.md) and [upstream cache handling](https://github.com/romaintb/terminalist/blob/83f8b8c/src/storage.rs).

## Maintaining this comparison

When updating the comparison, refresh the two commit links above and check each workflow against both branches. Remove differences that have been resolved in either edition. The [live GitHub comparison](https://github.com/romaintb/terminalist/compare/rsheyd:main...main) shows commit history. The [Edge feature ledger](POST_PR188_CHANGES.md) records earlier development and upstream proposals.
