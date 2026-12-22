---
id: "FIX.914"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a6dfee5f4f8d 2026-12-05"
asked_user: "2026-12-08 a6dfee5f4f8d bc65197b1ba6fe04 the user decided 2026-12-08 evening: \"I can refresh the page, no need to wait for pictures.\""
closed: "2026-12-08"
---

# FIX.914 — found.json carries an echo of the previous bake's land: levels offset and stairwell portal spots drift with no map edit
## Goal and scope

The user, 2026-12-04, of Fable's finding "found.json carries an echo of the previous bake's land, so the bake never settles. It
drifts even with no map edit.": "This one needs to be fixed".

found.json's `bake` section (tools/found_gd/steps/bake_answer.gd, read by bake/spaces.py) must be a function of the map and the hand layers
alone: two lands give the same section. The bake adds whatever depends on the land from the land it makes itself.

Owned paths: tools/found_gd/steps/bake_answer.gd, data/schemas/bake_answer.json, bake/spaces.py, bake/miniature_levels.py, bake/surface_io.py
(under_water), bake/fall_beds.py, their tests. Not touched: tools/found_gd/layout/layout_placement.gd (the game still stands a space at its
land + relief; only the bake answer stops copying that relief).

Fact and owner: space.level (docs/contracts/facts.json): the relief inside the front room in the bake is bake/miniature_levels.py
relief_of(); record found.json bake.levels `lift` and bake.spaces `relief_at`. Two forbids added (no `get("relief"` in the bake's
GDScript, no read of a levels `offset` in the bake's Python); room.on_ground's FIX.366 fallback (`"lift" in v else`) is gone (known []).

## Acceptance

- found.json `bake.levels[room]` holds `space`, `lift`, `storey`; no `offset`. A space that stands on its front room's ground at a
  spot (LayoutPlacement.stand(): level `on_ground`) carries `relief_at` [east, north] units off the front room's middle (the front
  fit's `toward` turned back, from place(): the map's).
- The front Portal of a space the rules seated at its front room's stairwell (footprint_by "stairwell": Storeys.place_vertical(),
  where RoomLayout places the way on the land) names the front room's middle as its `at` (the bake reads it only as a warp anchor,
  spaces.py front_at). A hand's stated spot is kept.
- The bake: miniature_levels() stands every room at level + lift + relief_of(space), the relief read off THIS bake's plane of the
  front room (gx, gy at the spot). off_storey_rows(), drawn_floors() and the under-water bed read the lift alone (they read the
  ground under the room itself, so the front room's relief does not belong there).
- `found bake-input` against two different lands gives the same `bake` section (Godot proof below).

## Validation

Python (this branch): tests/test_miniature_levels.py (the relief follows the plane given, never an answer's `offset`; no spot, no
relief), tests/test_bake_spaces.py (spaces.py reads only the schema's keys: the schema has no `offset`, so a read of it fails),
tests/test_fact_owners.py (the forbids), and the modules tools/pick_tests.py picks for the changed files.

Godot proof (to run when the coordinator frees a slot; not run yet, so no Fixes: trailer). Two kept lands, same map and overlays:

    tools/worktree_setup.sh
    mkdir -p <storage>/found-echo
    for k in 20261204-104439.h7QH 20261204-191948.qHxj; do
      MUME_WORLD_FINE=<storage>/release-keep/$k/land tools/godot_slot.sh ./run.sh --headless --no-header --script tools/found.gd -- \
        --map=$(tools/store_paths.py map) bake-input --out=<storage>/found-echo/bake-$k.json || break
    done
    python3 -c 'import json,sys; a,b=(json.load(open(f)) for f in sys.argv[1:]); a.pop("layers",None); b.pop("layers",None); print("SAME" if a==b else "DIFFER: "+", ".join(k for k in a if a.get(k)!=b.get(k)))' \
      <storage>/found-echo/bake-20261204-104439.h7QH.json <storage>/found-echo/bake-20261204-191948.qHxj.json

Must print SAME. Then the regenerated found.json (tools/found_refresh.sh, the one writer) lands with this branch: tests/found_fresh_smoke.gd
holds found.json to the schema, which has no `offset` any more, so main's found.json fails it until refreshed.

## Decisions and evidence

- Evidence: git diffs of data/overlays/found.json at c51e329eb, 3324bbabe, b44640b71: room 9211's offset 0.521 -> 0.393 -> 0.293 with
  no map edit; 73 of 79 rows of round 3 were this drift, 5 portal spots moved by 0.001-0.085 cells (all fronts entered up or down).
  110305 Small Cottage's relief halved each refresh (2.344 -> 1.157 -> 0.563): a feedback, the miniature's own plate is part of the
  land the next refresh reads its relief from. Fable: storage/coordinator/FABLE-bake-deep-dive.md, Step 0 and short answer point 2.
- Cause: bake_answer.gd wrote `offset` = band_lift + the space's `relief`, which LayoutPlacement.stand() reads off the baked ground
  (`ground.at` of data/world) at the front room spot; bake/miniature_levels.py stood the rooms at level + offset.
- Decision (Fable's design, step 1 of the roadmap): the relief belongs to the bake. Its source is the bake's own plane of the front
  room (room_planes' (h, gx, gy)): the only land the bake has when it stands the miniatures (miniature_levels() runs inside the
  planes solve, before the fine land). The fine land of the last keep reads relief 0.0 at 60 of the 68 spots (the plates are flat),
  so it is no better source, and reading it again would bring the echo back.
- Decision: the readers that read the ground under the lifted room itself (off_storey_rows, drawn_floors, the under-water bed) take
  the lift alone: adding the front room's relief there counted it on a ground that is not the front room's.

### Design note: the one-time move (measured)

Measured in Python on the keep 20261204-191948.qHxj (its bake_input.json and planes2/room_planes.json, i.e. what that bake would have
stood with this rule; spot from the front Portal's `at`; script in the session's scratch, measure2.py): 103 of the 444 rooms in
`levels`, in 72 spaces, move once; median 0.13, 90th percentile 0.59; 37 over 0.25, 2 over 1.0.

- Over a walk step (2.4), FLAG: 7298, space:the-hunter-s-lodge (front 99911 south): old relief -4.5, new +0.076, moves up 4.58. The
  old -4.5 sits exactly on the spot's distance (4.496 units): its plate is under its own spot, so it echoed itself at a fixed point
  4.5 under its front room. On the new rule it stands on its front room's ground. Needs a look at the next acceptance.
- Over 1.0: 5704, the Entrance Hall of the Temple (front 5705): -0.477 -> +0.899, up 1.38.
- 0.6-0.8: Overgrown Farmyard (18760-18763) down 0.80; Inside a Farm House 13982 down 0.68; Small Cottage 110305 down 0.65; A Stone
  Farmhouse 2247 down 0.64.
- The rest (about 95 rooms) under 0.6. "cells" spaces do not move (their level is the median of the planes less the offsets: the relief
  cancels in the floors).
- Portal spots: the front Portals of spaces seated at a stairwell move to their front room's middle, up to 0.61 cells. The bake reads
  them only as the warp anchor of a drawn-away space with no footprint (bake/warp.py stand_of()); nothing drawn moves by them.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: fix/found-echo (see Slice blocks)
Implemented: see Slice 1.
Validation: Python as above; Godot proof not run (a package bake held the memory).
Next action: run the Godot proof above; then found_refresh.sh writes the new found.json and the branch lands with it (Fixes: FIX.914).
Blockers / unverified: the Godot proof; whether the game's frame (LayoutPlacement.stand(), land + its own relief at the spot) and the
bake's stands agree on the moved miniatures (FIX.792 owns making space.level one rule).

Slice 1 (fix/found-echo @ 6ccf1fb8c..4ce6c304c, 2026-12-04): writer (bake_answer.gd: levels without offset, relief_at, stairwell
front `at` at the front room's middle), schema, reader (spaces.py), relief_of() in miniature_levels.py, lift-only readers
(off_storey_rows, drawn_floors, surface_io under_water, fall_beds), facts forbids. Python: the 14 side/house modules first failed only for
store files missing in the fresh worktree; after tools/worktree_setup.sh all picked modules pass. Godot proof and quick_gate not run
(the package bake held the memory). found.json is not regenerated here (its one writer is found_refresh.sh at landing).

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): The ask is that found.json's bake section stays identical between two lands when nothing is edited. A picture cannot show that. The 9211 bridge and the 110305 ruin look ordinary, but one bake's look cannot show drift between bakes.
Missing view: No room view can show this: prove it instead. Run found_refresh twice on the same map and hand layers; the bake section (levels' lift and the spaces' relief_at) must be byte-identical, with the stairwell front spots at 9211 and 110305 unchanged.
