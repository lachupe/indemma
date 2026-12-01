---
id: "FEAT.122"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/heights"
legacy_id: "FEAT.122"
owner: "unassigned"
---

# FEAT.122 — Silent rooms in the height solve: a listed room takes its height from its neighbours and pushes on none

## Closing evidence

Closed 2026-10-29 as done: merged to main (06db2a8a9 "Merge FEAT.122: silent rooms in the height solve"), tests/test_silent_rooms.py, bake.json heights.silent == []; it lands as a tool with no entry (Landing, below). Triage 2026-10-29 (critic-tickets D1-12).

## Request

MAPEDIT.140: placed beside the trail 15235, Slopes of Caradhras 119159 alone raised Hollin and the western Redhorn road
about 7 (bisect bakes of 2026-10-27; redhorn_pass_smoke). The user, 2026-10-27: "Can you somehow silent this rooms
influence and just place it next to others? If needed as instance or miniature?", then, on silencing it: "in general I
would object doing so, but in this case it looks more of good deed", and asked for a better general answer for such loud
rooms than a one-room miniature (which only works because local spaces are left out of the solve). Why the solve tips
is studied apart (the why-the-height-solve-tips session); this is the explicit, reversible hand answer.

## What it is

`data/world/bake.json` `heights.silent`, beside `heights.lifts`: entries {id HQ.n, rooms, reason, author, made, undo
(an "Undo:" line), request?}. Listed rooms only, never a rule. A listed room of the main body on level 0 stays a plain
room of the map (no local space, no miniature) and:

- no other room hears it: it is left out of every other room's equation in the first solve (the terrain lift's
  smoothing, the Gauss-Seidel sweeps), the readings' pass (no reading on its exits, no wire to it), the clamps (beside
  it the other room is held, it takes the step's excess), the water's banks, the river's spread, and an area's solve
  (no room of the area, no exit of it, no bank) (bake/room_heights.py, readings.py, area_solve.py);
- it is placed last from the rooms round it as they stand: the first solve's equation with only itself free, its own
  lift, then within each step's limit of every neighbour, it alone moving (room_heights.listen());
- in the story's solve (story_enforce) it is in no room's springs or inequalities; after that solve it moves with its
  neighbours (the mean of their moves over its wires), within the walked steps' limits, then over or under them as its
  ups, downs and the hand's statements need, the exits last (story.story_listen()).
- Not silenced, and said so: an entry missing a field (skipped), a room off the land or of the river's channel
  (not_silenced). heights.json `hand_silent` reports each entry with the placed rooms' heights and the limits the rooms
  round them allowed; the story report's `silent` lists was/now and whether its needs could all be met (`short`).

Shipped with no entry (`"silent": []`): the bake's output is unchanged until a hand lists a room. Tried first on 119159
Slopes of Caradhras (MAPEDIT.140, HQ.1 on branch claude/feat-silent-rooms): see Validation.

## Acceptance

- Silencing a room leaves every other room's height exactly as if the room's own prior/words said nothing
  (tests/test_silent_rooms.py, bit for bit on a made-up strip); the silent room stands within a walked step of its neighbours.
- With an empty list nothing changes (the code paths are no-ops; the bake's own tests as on main).
- On a real bake a listed room is placed from its neighbours and reported (heights.hand_silent, story.silent).

## Validation

Unit: `python3 -m unittest tests/test_silent_rooms.py` (arch): 3 OK. tests/test_world_bake.py: only the known
self-check failure of the committed world pack (LH.3 summit, as on the caradhras branch).
Trial bake (arch, ~/mume/mume3d-silent release.sh --run --no-push, found accepted locally, nothing
committed of it; log ~/mume/storage/silent-rooms/release3.log): the marker ran (world.json heights.hand_silent: 119159
placed at 123.23 within its neighbours' limits 121.1-123.23; story.silent 123.23 -> 123.25), but the land did NOT go
back: 15104 Hollin 71.07 (main 64.2), 15269 131.50 over 15270 127.45 (main 124.9 under 128.0), 118959 57.25 (main
91.1). The same as the piece without the marker: redhorn_pass_smoke would fail as before (not run).

## Why it does not cure MAPEDIT.140 (FIX.303)

The why-the-height-solve-tips session found the cause (FIX.303, branch claude/fix-warp-mmapper-cells 2a03a0a8c):
119159 is bake.json `named` "Caradhras"'s only control point of the Arda warp, and the warp was fitted after the hand
moves, so moving 119159 moved Arda's heightmap under the whole region (2.3 km at Hollin). Every room's prior changed;
no spring of 119159 was involved. The trial above confirms it: silencing 119159 in every solve changes nothing outside
it. With FIX.303, 119159 needs no marker and no miniature.

## Landing

The user, 2026-10-27, on the finding that it works but does not cure MAPEDIT.140: "But, does the new feature work? If so,
land it?". Lands as a tool with no entry; MAPEDIT.140 goes with FIX.303 instead.

## Handoff / resume

Updated: 2026-10-27
Branch: claude/feat122-silent-rooms (from origin/main 1f477e47e): the feature, its test, this record, `heights.silent: []`.
The trial branch claude/feat-silent-rooms (on the caradhras branch, with HQ.1 and the piece) is evidence only, not to
land.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed (TS-8 / bake gate records)
