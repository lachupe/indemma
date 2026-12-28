---
id: "FEAT.857"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
verification: {"scenario": "Reconnect the same character and reopen history after restart without mixing characters or counting offline time."}
topic_plan: "docs/plan/player-statistics.md"
---

# FEAT.857 — Save and revisit adventures across reconnects
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Store local per-character summaries and events. Support saving, rating, bookmarks and deletion. Evaluate WebCockpit’s one-hour reconnect and 14-day unsaved retention before setting policy. Preserve saved sessions. Deferred under FEAT.852. User “Write this down as track and tickets, this is not our main profile at the moment.”

Depends on FEAT.854.

## Acceptance

- Reconnect the same character and reopen history after restart without mixing characters or counting offline time.

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Deferred 2026-12-28. No implementation or live verification yet.
