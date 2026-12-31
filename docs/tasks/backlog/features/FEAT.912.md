---
id: "FEAT.912"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House kit worker"
verification: {"visual": "From 63 the gallery opening shows in one unbroken rock wall that rises into the dark; from 97311 the mountains and the pool are seen; the stair looks as before"}
topic_plan: "self"
fast_check: "place_envelope_smoke"
deep_check: "cave shell tests, landing gate and pictures after the planned bake"
implementers: ["House kit worker", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "feat/912-gabil-cavern-1230"
worktree: "mume3d-hk-gabil"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "House kit worker", "machine": "archalpha", "worktree": "mume3d-hk-gabil", "branch": "feat/912-gabil-cavern-1230", "started": "2026-12-30T10:08:54Z"}
---

# FEAT.912 — Gabil Felak as one real cavern: cave shell, stair in the cliff, gallery above
## Goal and scope

Request (the user, 2026-12-30, on a picture of 61 at the spiral stair): "Uhh no, i do not like it. Why not use cave code for this? As it looks like, you replaced the old wall kit with some new. There is the same hard cutoff line, because the kit cannot go any higher. Then there are straigh lines of the nearby rooms, which are not integrated well into the cavern either. And what about the second floor - it is hanging out there, in the air? Is it in the same cavern? If it is, we need a proper concept and a proper build". Later the same hour: "The stairway is cool though".
Outcome: the nine rooms of Gabil Felak (60-64, 66-68, 73) are one cave shell, as Felak Mahal 22 and 25 are; the spiral stair keeps its look and stands in the south cliff; above it 48, 97311 and 97310 open north over the cavern; solid rock stands toward the apartments cavern 97325-97328.
Replaces the rock drawn over the kit walls for MAPEDIT.1622, 1623 and 1624 (branch fix/gabil-felak-1230, never landed).
Constraints: the three mountains, pool 66, the smooth dry floor and every exit stay. The ramp 97313 belongs to another session. Goes with a planned bake, none of its own.

## Acceptance

- No wall kit piece on the nine rooms, and no top edge of the rock below the dark.
- From 63 the "large opening in the south wall" is seen above; from 97311 one looks north over the cavern.
- Nothing of 97325-97328 is seen from the nine rooms except through 97368.
- The stair 18059 to 48 looks as before and is walked both ways.

## Validation

Capture rooms: 63, 61, 60, 66, 97311, 48
place_envelope_smoke and the cave shell tests; plan and south elevation to scale before any code.

## Decisions and evidence

- Concept, draft 1, with the room texts and positions: `storage/topics/gabil-felak-1230/CONCEPT-CAVERN.md`. The dwarven architect corrects and owns it.
- Open: the height of the gallery. The texts say fifty feet, the layout has one storey, and the ramp 97313 closes the loop.

## Handoff / resume

Updated: 2026-12-30

## Note 2026-12-30

The user, 2026-12-30: "Keep the black higher then the peaks". The vault and the darkness lie above the tops of all three carved mountains; every peak is seen whole and none is shrunk for it.

## Note 2026-12-30

Measured plan and scale drawings: storage/topics/gabil-felak-1230/design-912 (PLAN-912.md). Black at 36 m, air over every tip; street at +9.2 m waits for the user (MAPEDIT.176 set its storey) and the design for the architect. No code yet.

## Note 2026-12-30

The user, 2026-12-30, on the street at 9.2 m instead of 4.6 m: "If this is what the descriptions and the layout say - go on". Checked: 63 and 48 both say fifty feet; 9.2 m is what the loop allows. No text names a stair in 97309, and on MAPEDIT.176 the user asked to "slowly drop the elevation going east", so the way back down is proposed as a gentle fall of 97311-97310-97309 (near 1 in 10), not a stair.

## Note 2026-12-30

Job A done: the rock shell with its seven openings, feat/912-gabil-cavern-1230 @ da1a0d95e9. Outline within 1.5 m of the old box line 60 to 11 percent, longest straight stretch 24 to 12 m, black from 36 m over all three peaks, no open edges. Mesh checks only: no Godot, no bake, frame compare still to run. Job B (street heights, slope, drawing, pool water) in work; job C (client) after it.

## Note 2026-12-30

Architect's next checks on the shell before a bake: full width at the thresholds, the 4 cm sill offsets, the 153 floor samples without floor, wall slivers, reveal edges recounted; then the 64-tread stair with the gallery views. The evenly spaced ledges of the wall go with FEAT.920. Job B is at c811051b1e; job C (client) in work.

## Note 2026-12-30

Job C, the client half, is on the branch: feat/912-gabil-cavern-1230 @ d9cf760742. Cavern and street drawn together by a named rule (3 rooms more from the cavern, 13 from the street), stair climbs 9.2 m with the same treads, pierced parapet and well rail from dwarven house parts, water face in the pool, figure stands near the openings. No engine run and no bake yet; independent review in work. The dark wet patches round the pool stay as they are for now.

## Note 2026-12-31

31 Dec: second review of 70fd26c397: fix first. The bake would stop at step 7k; open arches still walled by graded_hall.gd; exact mends in storage/topics/gabil-felak-1230/REVIEW-2.md. No worker on it yet.
