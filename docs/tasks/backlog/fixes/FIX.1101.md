---
id: "FIX.1101"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fc5dee4fbdce 2026-12-12"
asked_user: "2026-12-16 fc5dee4fbdce 998271641106ca04 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1101 — Instance rooms' natural floors hidden by their frames after pkg29 (794, 5616, ...)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

All 12 rooms the smoke named have a floor_look in their materials (common/shrine/temple), so MAPEDIT.1436 lays their floor and PlaceFloor.natural_terrain gives "" by design. The smoke now counts rooms in catalogue.laid_floors as laid, not missing. No game change.

## Handoff / resume

Updated: 2026-12-12 Europe
Commit: branch fix/pkg29-map-reds
Implemented: instance_floors_smoke counts laid floors.
Validation: quick_gate plain on the branch (see PLEASE LAND)
Next action: none.
Blockers / unverified: none

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: Every instance room has its floor terrain; no natural floor is hidden by its frame: ["794 Small Earthchamber (natural floor MOUNTAINS hidden by its frame)", "5616 The Hidden Passage (natural floor MOUNTAINS hidden by its frame)", "5621 Dark Hallway (natural floor MOUNTAINS hidden by its frame)", "12348 Dwarven Tunnel (natural floor MOUNTAINS hidden by its frame)", "12349 Dwarven T

Log: <storage>/tmp/indemma-gate-2266057/main-map/instance_floors_smoke.log. pkg29's landing gate did not run this test.
