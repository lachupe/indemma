---
id: "FEAT.856"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
verification: {"scenario": "The compact panel and Statistics tab agree on duration, XP and TP, rates, next level and kill totals."}
topic_plan: "docs/plan/player-statistics.md"
---

# FEAT.856 — Show live hunt statistics and a character sheet breakdown
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Use recorded events. Include rate graphs, sortable mob and PvP tables, per-kill average and median, deaths, milestones and allies. Keep the panel optional. Separate gross rates from net gains. Deferred under FEAT.852. User “Write this down as track and tickets, this is not our main profile at the moment.”

Depends on FEAT.854 and FEAT.855.

## Acceptance

- The compact panel and Statistics tab agree on duration, XP and TP, rates, next level and kill totals.

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Deferred 2026-12-28. No implementation or live verification yet.
