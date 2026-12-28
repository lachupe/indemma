---
id: "FEAT.858"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
verification: {"scenario": "Ratings start only after five positive mob kills and a player kill never changes the reference median."}
topic_plan: "docs/plan/player-statistics.md"
---

# FEAT.858 — Rate recent kills against the character’s hunt
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Optional extension after attribution. Compare against the last 30 positive mob awards. Exclude ambiguous awards. Show the most recent kill and relative quality without replacing exact XP. Deferred under FEAT.852. User “Write this down as track and tickets, this is not our main profile at the moment.”

Depends on FEAT.855.

## Acceptance

- Ratings start only after five positive mob kills and a player kill never changes the reference median.

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Deferred 2026-12-28. No implementation or live verification yet.
