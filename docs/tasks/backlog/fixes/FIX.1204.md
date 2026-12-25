---
id: "FIX.1204"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "120512 shows no field of identical grey cones", "scenario": "the dressing field variety rule check passes: no dense field repeats one model past the stated share unless the words name it"}
topic_plan: "self"
fast_check: "test_dressing_field_variety"
deep_check: "capture of 120512 after landing"
implementers: ["60a59fa4", "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "9ede0b25-0325-42b0-b190-0bb62d02a354", "Laptop stabilization"]
landed: "29f0ce902b17 2026-12-20"
requests: ["de023230bdde834165d6e9763aeff632"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1204 — Dressing props repeat one identical model in dense fields (the grey cones at Greenway): find their source and give the field the variety and count the room's words ask
## Goal and scope

Request: request de023230bdde834165d6e9763aeff632 (2026-12-16 22:13, the user's install), room 120512 Greenway: "Please, get rid of this horse. And check where the cones come from. Why so many, why exactly the same ones". Picture: <keep>/finds/request-pictures/de023230bdde834165d6e9763aeff632.webp (a field of dozens of identical grey low-poly cones over the grass behind a horse and cart). The horse is the map edit (filed beside this ticket); this ticket is the cones.
Outcome: find which drawer lays the cones (props, dressing, foliage or rock scatter) and why one model repeats in a dense field; the field gets the count and the variety the room's words ask, from the one owner of that dressing.
Depends on: none known.
Constraints: ADR 0212; tests guard the rule (no dense field of one identical model unless the words ask it), not today's counts.

Fact and owner: to look up (tools/facts.py who) when work starts.

## Acceptance

- The drawer of the cones is named, with why it lays so many of one model.
- A rule check: a dressing field never repeats one model past a stated share unless the words name it.
- 120512 shows no field of identical cones.

## Validation

The rule check; a picture of 120512 after landing.

Named checks: a new test: test_dressing_field_variety.py (to be written by the fix: a dressing field never repeats one model past a stated share unless the words name it).

## Decisions and evidence

Filed 2026-12-17 by the Stabilization session (request intake). Duplicate check: "same cones", "identical props repeated", "120512": no hit.

Drawer named (2026-12-19): the cones are the brush dressing of the BRUSH rooms beside the road (120789 Thick Brush, 120788, 120845; TerrainPlacing.dress_brush under DressingSite.place, owner of room.dressing_rows). Every brush room drew from one pool (bush_dry, bush_thorn, plant, bush_dry_b, bush_small) with a pick biased to the first entries: bush_dry, bush_thorn and bush_dry_b are the same Meshy rustic bush family drawn from their reduced copies in a tan tint, so the field read as one grey cone repeated (120789: 10 bush_dry and 8 bush_thorn of 22 shrubs). The count was five patches of five to nine on a hash, not the words.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: claude/fix-1204-1205-greenway-e7ae5f @ 29f0ce902b (PLEASE LAND sent; gate 5 of 5, needs a bake)
Implemented: TerrainPlacing.dress_brush picks the room's shrubs by its words (look thorny/dry/green/mixed, amount dense/some/sparse), four distinct kinds per room by a hash of the room (ADR 0133), dealt evenly; NatureKit.BRUSH_LOOKS; UNDERGROWTH brush is their union.
Validation: tests/dressing_field_variety_smoke.gd passes on the test machine; capture of 120512 before the change reproduces the grey cones (storage tmp/f1204-before).
Next action: after the package bake, capture 120512 looking east (the field beside the cart).
Blockers / unverified: the look in game needs the bake (the game reads the bake's dressing rows).

## Capture

Capture rooms: 120512
Look from the south at the field of grey cones.

## Request link 2026-12-22

the cones half of the request is this ticket; the horse half was filed as MAPEDIT.1458 (requests de023230bdde834165d6e9763aeff632)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
