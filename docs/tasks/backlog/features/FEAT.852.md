---
id: "FEAT.852"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
fast_check: "Review the session event ledger"
deep_check: "Compare the live and saved views after reconnect and character switch"
verification: {"scenario": "Replay a solo hunt and a reconnecting group hunt and reconcile both with MUME totals"}
topic_plan: "docs/plan/player-statistics.md"
---

# FEAT.852 — Player statistics track — review an adventure and compare sessions
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Review progress across adventures. Keep the lightweight XP notification independently selectable. Follow the [track plan](../../../plan/player-statistics.md).

Depends on Track umbrella.

## Acceptance

- Replay a solo hunt and a reconnecting group hunt and reconcile both with MUME totals

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Deferred 2026-12-28. No implementation or live verification yet.
