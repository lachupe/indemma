---
id: "FIX.607"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.607 — Prior relief rises inside a room's own cell with no face or reading asking for it
## Goal and scope

A room's own cell carries land standing over the room's floor where nothing asks for it: no up face toward a higher
neighbour, no reading or hand line. Seen at MAPEDIT.752 (Upon the Peak of Zirakzigil 38005: 193.5 in the north-west corner
of its cell over the floor 190, beside three death drops). Judge with pictures first; do not build a rule before that
(the coordinator, 2026-11-22, after the user's standing rule: hand fixes for single odd places over broad rules).

Mechanism (code reading, not proven by a bake): bake/planes_region.py stand_areas_step keeps a natural room's flat core at
CORE_KEEP points a side and gives the rest of the cell up on each side that carries a face (a death drop is one). The
given-up points are free in membrane_step, which solves r = h - B, so they follow the prior B (the mountains' relief)
where no target holds them, and can rise over the floor.

## Acceptance

- Decided with the user from pictures of the worst rooms below: which are defects, which are rightly high.
- If a rule follows: it leaves canyon walls (tools/land_trench.py bodies), word cliffs and up faces alone; one place at a time
  stays a hand line (data/overlays/massifs.json, one room's cell as a plateau, as MS.2 for 38005).

## Validation

Census on the shipped world (heights.json + height_fine.bin), cores on the land; a measure, not a test. Scripts were
scratch (arch ~/mume/storage/tmp/gb_over_floor2.py, gb_over_floor3.py); pictures ../storage/ground-bumps/main2 on arch.

## Decisions and evidence

Census of main 6ff034652 (21068 rooms of storey 0 with a core):

| Points counted | > 0.5 | > 2 | > 4 | > 8 |
|---|---|---|---|---|
| nearest a side with no higher neighbour and no up fact (wide) | 8183 | 2048 | 820 | 231 |
| nearest a death drop, down fact, or face to a room lower by over step_max 2.4 (narrow) | 2222 | 588 | 220 | 63 |

Worst (narrow): 8764 +42, 8266 +26, 8443 +19, 110400 +18, 2166 +18, 113151 +17, 7893 +17, 8700 +17, 8701 +16,
116014 +16, 119225 +16, 8685 +16, 8494 +15; wide also 8494 +33, 8512 +33, 14655 +31, 8232 +22. 38005 +3.5.

Pictures (2026-11-22):
- False positives: 8764 In a Deep Gully (its own canyon walls east, north, west: land_trench body), 8512 Gloomy Valley
  (sandstone valley walls, words). Any census must leave canyon bodies and word cliffs out.
- 14655 Green Moors: the bare rock mass in its south-east is the foot of the face up to Out on a Ledge 14672 (69.1, 46
  over the moor, one cell south, no exit); at the cone's slope the climb must start inside the moor's cell. Not this class:
  a hand cliff on its south side (data/overlays/readings.json side_kinds) would make it a wall at the edge, if wanted.
- Doubtful: 8494 South of the Trail (a slot between sheer walls, north toward the lower trail walled +15; words: mountains
  all round), 8232 Mountain Peak (south-east corner to 189 over 167; words put the higher top north).
- Defect: 38005 (MAPEDIT.752), fixed by hand: MS.2 (fix/ground-bumps).

## Handoff / resume

Updated: 2026-11-22
Commit: fix/ground-bumps
Implemented: nothing (census and pictures only)
Validation: none (no bake)
Next action: pictures of the narrow list's top 20 for the user's call
Blockers / unverified: the census reads the shipped land, not the planes stage's inputs (no dump without a bake)

## Under FIX.365 (2026-12-03)

Acceptance item of FIX.365 (P0, room.floor, one owner): this is a kind of bake/verify.py guarantee_faults()'s read-back list, closed when its kind reads 0 broken on a release.

## Decision 2026-12-11: closed

The user, 2026-12-11 (trackc-decide-1211): "Close, finished i am quite sure." The one real defect (38005) was fixed by hand (MS.2); the standing rule stays hand lines for single odd places, no broad rule. The census stays as evidence (the FIX.365 guarantee_faults kind holds any later case).
