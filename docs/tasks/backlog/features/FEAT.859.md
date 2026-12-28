---
id: "FEAT.859"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
verification: {"scenario": "A replay distinguishes observed rooms, fights, spells and coin changes from missing evidence."}
topic_plan: "docs/plan/player-statistics.md"
---

# FEAT.859 — Explore mapped adventures, combat efficiency and spell uptime
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Later feasibility work. Explore routes, kill and death locations, XP by area and group, combat duration, XP per fighting minute, spell coverage and money gained or spent. Show unknowns for missing evidence. Keep location history local. Deferred under FEAT.852. User “Write this down as track and tickets, this is not our main profile at the moment.”

Depends on FEAT.854 and FEAT.857.

## Acceptance

- A replay distinguishes observed rooms, fights, spells and coin changes from missing evidence.

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Deferred 2026-12-28. No implementation or live verification yet.
