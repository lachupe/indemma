---
id: "FIX.299"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "FIX.299"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.299 — Floating stones on the Nanduin cliff faces at 261 (boulders stand in the air on the face, seen on main 2026-10-26)
## Goal and scope

The user, 2026-10-26, on the package 15 pictures: "there are floating stones". At 261 (Nanduin, the sandstone cliff over the
river) dark boulders stand in the air on the cliff face, off the land; the same in the pictures with package 15 switched off
(INDEMMA_FACE_SKINS=0), so main's, not FEAT.91 package 15's. Pictures: arch ~/mume/storage/tmp/overhangs-1026/{before,after}/
r261-y120.png, r261-y240.png (main f8fd482e9 plus package 15, before = skins off).

## Acceptance

- No boulder or loose stone stands off the drawn land on a face (sits on it or is left out); a census over the map gives the
  count before and after.
- The rule that seats stones on steep faces is fixed, not single rooms hidden.

## Validation

- `tests/floating_stones_smoke.gd` (fast, no map): `RoomBorders.against_a_face()` on made-up grounds, and a lip laid along a
  bank face's foot (as 261's) with no rock astride the face by the census's own measure; fails on the old rule (every run had
  rocks 0.9 to 4.6 into the face), passes on the new.
- `tools/floating_stones_census.gd` (map-wide, 21269 rooms built alone, ~5 min on arch; `--room=ID` for a window):
  every border batch piece against the ground it is seated on (GroundHeight with its cut faces), hanging (> 0.3 over it all
  round) or astride a face (the ground over its footprint rising more than half its height above its middle, steeper than
  1.2). Logs: arch ~/mume/storage/tmp/fix299/census-{before,after}.log.
- `tools/quick_gate.sh floating_stones_smoke barrier_rocks_smoke face_dressing_smoke borders_smoke` on arch.
- Captures before/after (off screen): arch ~/mume/storage/tmp/fix299/{before,after}/ r261-y120, r261-y240, r261-near-y240,
  r261-near-y150, r113897-n (Turn in a Ridge Trail, face scree), r2164-s (Ranger's Hill), r7714-n (Bend in the River, rocks).

## Decisions and evidence

- Layer: the river room's own border rocks (BarrierRocks, `lip` accent, RoomBorders.build_rock_run()); hiding `lip` in a
  capture removes them. 261 (WATER, closed south side) has its bank face rising inside the room, 2 to 3 units in from the
  side line, 75 degrees, 18 to 25 high; the water at 17.3. The lip's rocks stood 3.5 in, their middles on the narrow strip at
  the face's foot and their backs (1.5 units of reach) in the face: half in the cliff, half in the air before it.
- Cause: the seat's face test (`on_a_face()`) reads the ground only 0.35 round a piece's middle; a face crossing the rest of
  its footprint went unseen. The same in RoomBorders' natural runs (cairns, hedgerows, reeds), their extras and
  FaceDressing (its scree, bushes and tufts). The seat's ground itself (GroundHeight, cut aware) is right; no bake moved it.
- Fix: `RoomBorders.against_a_face(ground, at, reach, tall)`: the ground at a half, four fifths and the whole of the reach,
  8 ways, rising over the middle by more than half the piece's height and steeper than 1.2 is a face through it. The piece
  steps in off it as for on_a_face() (up to 2.4, FaceDressing 3.2), else is left out; an extra is left out. No bake.
- Census (GroundHeight; stones = lip, rocks, rim_stone, cairns, extra, face_stone): before 1272 off the land (lip 338,
  rocks 327, face_stone 462, cairns 97, rim_stone 27, extra 21), after 1 (a cairn at 8720 whose kit radius is narrower
  than its mesh, 1.4 rise). All layers 3712 -> 576; the rest are not stones: growth barriers 484 (GrowthBarrier's own
  planner), fences 34, walls 16 (LEVEL pieces), hedges 26, openings 14, one tuft. 261 and 260's window: 0 off.
- The rocks round 261 now sit at the waterline at the face's foot (fewer of them); hand-on look by the user not done.

## Handoff / resume

Updated: 2026-10-26 CET
Commit: branch claude/fix-299-floating-stones-f9f860 (see the landing report for the SHA)
Implemented: against_a_face() in the seat of border rocks, natural runs, extras and face dressing; census and smoke.
Validation: see Validation (quick gate on arch).
Next action: integrator lands; the user looks at 261.
Blockers / unverified: the user's eye on 261 in the game; growth barriers, fences and walls against faces (census 534) are
  left, not stones: a follow-up if wanted.
Proposed TODO / changelog text: FIX.299: border stones no longer stand stuck on cliff faces (261 Nan Duin): a face rising
  through a rock's footprint, not only its middle, moves it off the face or leaves it out; map-wide 1272 stones -> 1.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: handoff: stones off faces, map-wide 1272 -> 1; tests/floating_stones_smoke.gd exists; waits for user look at 261
