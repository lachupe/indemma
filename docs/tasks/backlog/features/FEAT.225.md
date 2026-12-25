---
id: "FEAT.225"
kind: "feature"
status: "done"
priority: "P2"
area: "readings"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Decisions 2026-12-08 (the user, in the arch Release train session)

- "We can actually run the batch API rooms reading session." and "Yes, use batch API for all of this."
- Scope widened from the land reading to a full place reading of EVERY room (outdoors, indoors, underground): "Try then
  to collect additional or as much as possible data, which will as Blue mountain studies, assist in looksmaxing the
  places. We need places natur, we need to know what we can place in the rooms, what is happening in the rooms, or may
  be happening because of the surroundings."
- Blocks per room (proposed in the session, the user went ahead): 1 the place (what it is, builders/users, state,
  wealth); 2 nature (ground cover, plants by layer with species/size/density, rocks, water, season and weather cues);
  3 what the words name (kind, count, size, material, colour, condition, where in the room, quote; fills the census's
  empty look column, FEAT.126); 4 what fits but is not named (from the place's purpose and the neighbours, each with its
  reason; marked inferred, a suggestion for the user, never applied as stated); 5 what is happening (life, motion,
  work, animals, smoke, water, fire; and what the surroundings make likely); 6 sounds and smells with here/next/far
  (FEAT.531 step 4); 7 ways up and down by kind (FEAT.272); 8 the look palette (wall/floor/ceiling material and
  colour, stone and wood). The lc-2 land fields stay. Each request carries the neighbours' names and summaries (S0).
- Outputs: stored readings as today (data/world/readings, text-hash staleness), generated layers per block, per-area
  curator cards in the Blue Mountains form, and a shopping list of kinds named or fitting that nothing draws.
- Budget: the $100 of 2026-11-11 was for the narrower reading; the full run waits for the measured estimate from a
  50-room trial (claude_batch.py estimate on the real prompt), told to the user before submit.
- The API key: the user's "dec 2026" key (linked as the batch tool's user config; never in a repository or log).

## Refresh 2026-12-22

Part of it is done, against "Implemented: nothing": the group reading gr-1 of 1,533 groups is stored (f4b329d5ea, 2026-12-09). Left: the room reading (lc-2) and what FEAT.582 (follow-up of gr-1) lists.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
