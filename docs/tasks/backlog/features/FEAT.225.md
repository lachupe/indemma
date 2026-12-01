---
id: "FEAT.225"
kind: "feature"
status: "open"
priority: "P2"
area: "readings"
renamed_from: []
owner: "unassigned"
---

# FEAT.225 — Reading v2: map facts, neighbourhood compiler, lc-2 room reading, group and area readings
## Goal and scope

The user is unhappy with past readings: rooms named "Top of a Tree", "Canyon", "Dense trees surrounding" were applied as if nothing said so. Fable's finding: rr-6 reads most rooms right; the loss is between the reading and the land (a canyon verdict moves land 2.4 units whatever its size; the heightmap vetoes cliff rows on flat land; no object above the room, so a canyon of 8 rooms is 8 separate dips; the clutter takes density from the kit not the reading; names get no vote; forest rooms were out of lc-1).
Design (storage-notes/reviews/fable-reading-v2-extraction-2026-11-11.md) in stages:
- S0 (code, no model, 1-2 days, can run beside the bug fixes): `tools/land_compile.py`: the L0 map facts (height field from up/down pairs and `rises`, roles upper/lower, graph facts) and the L2 neighbourhood compiler (trench runs, hill bodies and ridge lines along exit paths, waterfall pairs, cave systems with mouths, river trees and deltas, forest patches, buildings, instance entrances). Writes `features.json` and `room_land.json` with `status: computed`, a calibration table and a contradiction report. Lands with no bake.
- S1: the lc-2 run (lc-1 widened: forest rooms, INDOORS/CITY for `floor`, a name_facts block where the name gets a 0.95 vote, enclosure, trees density/species/edge sides, amount, floor, `where: here|next|far`, `place`). Run once, after the lc-1 dry run (~$0.10) and the trial.
- S2: group readings (gr-1, only groups where L2 leaves an open question words can answer) and area readings (ar-1), L2 re-compiled as `computed+read`.
Application (the bake side) is FEAT.226, FEAT.227, FEAT.228 and FEAT.196.

## Acceptance

- S0: land_compile.py runs in seconds over the map and rr-6; a rule test on a made-up map (an 8-room canyon is one trench; a fall pair; a hill chain gives a ridge line); calibration rows for the user's examples agree.
- S1: lc-2 checker discard rate under 10%, quotes found, forest rooms (118365) and the name examples correct; merged to data/overlays/readings_land.json with provenance, listed in bake/stale.py.
- S2: groups and areas read; every value with confidence, quote and an explicit `unknown`.

## Validation

S0: the rule test plus a contradiction report read by hand; S1: `readings_land.py check --calibration`, 50 outputs hand-read, `claude_batch.py estimate` before any submit (stop over 1.5x); no bake until a stage reads the layer.

## Decisions and evidence

User decisions 2026-11-11: group reading on Opus within a $100 total budget (Fable estimate: S1 Sonnet low about $35, groups Opus about $38, areas Opus about $7); the full land reading runs once as lc-2 in 2-3 days, after the trial; land cover only from the reading; forest rooms are in the v2 reading. Open (Fable's ask): which room was the "Top of a Tree" (no such name is on today's map); the height unit of `h_rel` (4.6 a storey as the hand layers, or 3 as FEAT.146 I1).
Sources: storage-notes/reviews/fable-reading-v2-extraction-2026-11-11.md, fable-reading-land-canyons-2026-11-11.md (the lc-1 prompt on indemma-knowledge branch reading/land-canyons-1111 b3adda64, TOOL-SPEC.md for tools/readings_land.py), USER-READING-BRIEF-2026-11-11.md. Plan phases: S0 alongside phase 0-1, S1 and S2 before the hills phase of docs/current/plan-landscape-2026-11.md.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: S0: brief a Sonnet worker for tools/land_compile.py; the readings_land.py tool per TOOL-SPEC, then the ThinkPad dry run
Blockers / unverified: none
