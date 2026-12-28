---
id: "FEAT.855"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
verification: {"scenario": "A replay with simultaneous kills, delayed XP, witnessed deaths and noncombat awards preserves the exact session total."}
topic_plan: "docs/plan/player-statistics.md"
---

# FEAT.855 — Attribute XP to mob and player deaths
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Use existing combat and death events. Distinguish players, mobs and vanishing undead. Compare the WebCockpit 500 ms grouping approach. Keep uncertain awards separate and never count witnessed deaths as proven personal kills. Deferred under FEAT.852. User “Write this down as track and tickets, this is not our main profile at the moment.”

Depends on FEAT.854.

## Acceptance

- A replay with simultaneous kills, delayed XP, witnessed deaths and noncombat awards preserves the exact session total.

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Deferred 2026-12-28. No implementation or live verification yet.
