---
id: "FIX.969"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.969 — Front stairs off their plate: 326 rooms
## Goal and scope

A front stair (FrontStairs, front_stairs.json) never moves; the planes stage makes its room's flat core where its plate holds the
stairs (bake/planes_region.py core_holding_stairs(), cores_at_stairs()), within the bounds every core keeps (core_may_become(): its
own block, off other cores, no face side moved past, a step of land at most). The nb1207a bake (main 5639480934) names 326 rooms whose
front stairs no core within those bounds holds: the stairs stand off their plate there (before the branch about 329; the bounds are
right, the way-down rule's own; the plates part changed almost nothing on the map). Find why, by kind of room, and make the stairs stand
on ground the game reads as the room's.

Also (note b of the review): canyon_planes._take() spares ctx.stair_cores, now only the cores that MOVED (3 in that bake); the rule
should be "a core that holds its front stairs", moved or not.

Fact and owner: house.front / front stairs (src/shared/map/front_stairs.gd FrontStairs); the core: bake/planes_region.py.

## Acceptance

- planes_faces.json `front_stairs_unheld` empty (or each room left named with the reason the bounds give), and no front stair stands
  off its plate in the game's footing check (surface_plates.box_on_plate()).
- canyon_planes._take() spares every core that holds its stairs.

## Validation

The planes stage's report and log line ("rooms whose front stairs no core holds"); tests/test_front_stair_plates.py rule tests.

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator: 326 is not the intended result but a follow-up, no regression against main.
- The list: <storage>/bake-logs/20261207-012855-world (planes step log, first 20: 10037 10042 10067 10114 101445 101548 101636 101680
  101764 101838 101960 101984 102010 103031 10306 103414 103480 103764 1043 104669); the whole list is planes_faces.json
  `front_stairs_unheld` of that bake (data/world once the test machine's checkout is synced).
- The review's census on main before the bounds: land rooms with a front stair their plate did not hold: field 159, forest 75,
  hills 64, mountains 14, rock 11, city 6.

## Handoff / resume

Updated: 2026-12-07 Europe/Riga
Commit: fix/front-stair-inside-block
Implemented: the rule as given (ADR 0287): FrontStairs.inside_block() moves a front stair the rules placed (not a hand's) inward the
least until its box (opening_off / footprint_off) plus RoomGround.HOLE_MARGIN lies inside its room's block (its rectangle, dims x
Grid.SIZE); on the 2026-12-07 map 293 of 329 stairs move, 0.20 median, 1.18 at most (the block is the room's rectangle for 323 of the 329).
Note b: cores_at_stairs() returns the cores that hold their stairs, moved or not, and ctx.stair_cores is that set, so
canyon_planes._take() spares every one.
A stair whose support has its own point (a face, a frame front) keeps its spot (FrontStairs.at_a_face()); the census names it "at a face";
FIX.977 holds its plate. Supports placed from the spot (tree, hang, the way's model) carry no point and follow the spot.
Validation: tests/test_front_stair_plates.py; tests/front_stairs_smoke.gd (rule: a default spot plus the margin inside the block, made up
and on the baked file); the census (bake/tools/stair_bounds_census.py) after the bake.
Next action: bake coordinator's review, then a later batch's bake; re-run the census on it.
Blockers / unverified: none

## Diagnosis of the stair pictures (Bake reshaping coordinator's worker, 2026-12-08; note `<storage>/fix969/DIAGNOSIS.md`, pictures `fix969/diag/`)

The user saw no stair in the four development sheets (10037, 113197, 106509, 10042). Read-only diagnosis, per room:

- The two ways DOWN in the sheets (10042, 113197) are HIDDEN secret exits the capture's character has not found. By design the way is built but invisible, the land is not cut, and only a cover slab marks the spot (`RoomExits.hidden_down`, `cover_until_found`, ADR 0039, FIX.795 step 5). 113197's slab is visible. 10042's slab is in the tree but not in the picture: it lies at the plate's height while the stair stands off its plate on land drawn higher, so the land buries it (inferred; the land height was not measured). So the unheld-plate fault of this ticket has a visible consequence: a buried cover.
- Count: 211 of 395 down front stairs are behind a hidden undescribed door; 176 of those are also in the off-plate census (the candidates for a buried cover).
- Ways UP: 106509 draws its steps. 10037 (a hole up in natural rock) draws a rock column with a plank frame and no steps, the climb being a rope; whether that look is wanted is the user's call.
- Not determined: a ring of about 12 grey stones exactly round 10042's opening that is not part of the room view (source unknown: possibly a prop or cover clutter marking the hidden spot).

Redo for the pictures, when it fits: (1) 10042 and two more of the 176 with the cover's spot marked, to confirm "buried"; (2) the same down ways with the secrets FOUND (needs the found set-up of FIX.980; if no capture profile can do it yet, that is the blocker); (3) 10037 close, from the side, to judge the column.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: a872adf61a FIX.969 landed; follow-ups FIX.998-1000 342b067705
