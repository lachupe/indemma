---
id: "MAPEDIT.23"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.23"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "336-343"
closed: "2026-11-02"
---

# MAPEDIT.23 The ridge over the Old East Road (5558 On a Ridge) stands barely above the road

## Current triage

Ridge height hand adjustment still awaits next bake and verified road-relative height.

Evidence: ["TODO.md:336 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 336–343

- **MAPEDIT.23 The ridge over the Old East Road (5558 On a Ridge) stands barely above the road** *the user, 2026-10-10,
  in the game: "Shouldn't this room be higher the surrounding? 5558"*. Its words: "The view is spectacular up here on the
  ridge and down below, to the south, lies the Old East Road." After the one bake (cb9184de): 5558 at 6.81, its only exit
  north 5559 Rising Plains 5.08, the road south 5543 4.80, 5542 5.00; its neighbour 5572 "Ridge" at 4.80, lower than the
  plains beside the road (5573/5574 5.3-5.9). Y.1's per-room cap (2.3) could not lift it. Fix by hand (a single odd
  place): raise the ridge line (5558, 5572 and the ridge's other rooms east and west by their words) clearly over the
  road, a storey or so, in terrain_facts_hand, with the next bake (with the falls step, Y.15). Owner: the Open area
  session when the user says go for that bake.

## Handoff

### 2026-10-15 night-mapedits (batch night/mapedits: MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10)

Status then: open. Skipped in this batch (needs the land's bake): the only layer that can lift 5558 On a Ridge (313,-75; it has no
server id in adra.xml, so its key is its fp: fingerprint) and 5572 Ridge (314,-74, mume:1427500) is
data/world/terrain_facts_hand.json, which only tools/world_bake.py reads; a room `elevation` line would stand the
room's floor on a stamped square over the land (a straight-edged block on natural ground, as MAPEDIT.19 A was), and a
fact not baked changes nothing drawn. Proposed for the next bake (not written: an unbaked fact's effect on the step
caps cannot be checked here): `order` facts a=mume:4800525 (5543 Old East Road, south of 5558) b=5558 value 4.6;
a=mume:3166229 (5559 Rising Plains, 5558's only exit, "To the south a ridge rises up") b=5558 value 2.3;
a=5573 Plains beside the Road (south of 5572) b=mume:1427500 (5572, "down a short but steep slope ... a road") value
2.3; the bake owner checks the compass-exit step caps between 5558/5559 and 5572/5559/5561 against these. The ridge's
other rooms: west of 5558 the cell (312,-75) is empty and (311,-74) is Windswept Ground; east, 5572 ends the ridge
("The ridge that began far off to the west ends here"), so the ridge line is 5558 and 5572 only.

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

Status then: needs-verification. terrain_facts_hand.json could not do it (a hand line on a room of no applied area is
ignored), so a new listed-room input: bake.json `heights.lifts` (tools/world_bake.py room_heights(): added as a name's
lift after the solve and held in the clamps, the walked rooms beside it taking the step's excess; listed rooms only,
never a rule; tests/test_world_bake.py). On a Ridge (5558) +3: 6.8 -> 9.8, 5.0 over the Old East Road (5543, 4.8);
Ridge (5572) +3: 4.8 -> 7.8, over the plains beside the road (5573, 5.3); Rising Plains (5559), its only way, 5.1 ->
7.4 with it; the empty cell west (312,-75) rises 0.7-2.9. For the user's eye: MAPEDIT.23-5543-eyes-north (from the
road), -5558-from-south, -5558-wide (before/after). Undo: the two `lifts` lines out of bake.json, bake again.

### 2026-10-25 mapedit/23-ridge (the hand layers, not lifts)

The user, 2026-10-25, at 5558 On a Ridge (release 68327eeaa, screenshot: a low grassy hump with a rock lump and loose
boulders, the road side no drop): "mapedit 23. It is still too low and the exit south should be this lip like drop or at
least obvious that there is no exit." Shipped: 5558 9.67 (4.8 over the Old East Road 5543 at 4.85), 5572 12.78, 5559 8.43,
5560 5.96, 5561 6.82, 5573 5.28, 5542 5.04.

Status then: needs-verification (land inputs changed: a bake, then the planes stage). Changes:
- data/overlays/heights_hand.json HS.40 `set_in` [5543 Old East Road] north by 9.2: the road set into the ridge's foot,
  a hand cliff up from the road to On a Ridge's south edge (side_facts.set_in_facts(): way up, 9.2, 84 degrees, the
  planes stage orders 5558 over 5543 by 9.2, hard) - the lip, no walkable gap; 5543's north side has no exit.
- HS.41 `above` [5572 Ridge, 5573 Plains beside the Road] by 9.2: the ridge's other room along with it; its south side
  (no exit) by the land, steep (its words: "down a short but steep slope"), no hand cliff.
- data/overlays/land_hand.json LH.R2 ridge from 5558 west (toward 180, one cell, grade 0.2): "This ridge continues both
  to the east and west"; the cell west (312,-75) is empty; east the ridge is 5572. East of 5558 (5573, no exit) the land.
- data/world/bake.json heights.lifts: the two +3 lifts out (the statements replace them).

Expected after the bake: 5558 >= 14.05 (two storeys over 5543 4.85), a face up from the road on 5543's north side about
9 high at 84 degrees; 5572 >= 14.5 (over 5573 5.28); 5559, the only way (north, walked: no face), a ramp: its plane
tilts at most 0.25 a unit (FIELD), 5558's 0.4 (HILLS), so the two meet at the side's middle about 10.8 with 5559's
floor about 8.5-9 and its north edge meeting 5560 (5.96) about 7; 5572's ways: west to 5559 (walked, a ramp), north to
5561 (walked, 6.8: 5572 tilts down north), east to 5571 (CLIMB, 7.6). Check heights.json `statements` HS.40/HS.41
held, side_probes on 5543 n, and the step from 5559 to 5558 walked (no face on 5558's north side).
Undo: drop HS.40, HS.41 and LH.R2, put the two lifts back in bake.json.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
