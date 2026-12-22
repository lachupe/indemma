---
id: "FIX.688"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.688 — A gem bed's side that drops more than the land between can ease is a sheer, unowned face painted earth: make it an owned rock face
## Goal and scope

A gem bed (bake/socket_bed.py) is a whole-cell flat plate held at a level chosen without looking at the land across its
rim: a hand number, or the floor of its way in. Where a neighbouring held plate (another bed or a room's floor) stands at a
very different level with little free land between them, the whole drop collapses into one step between two fine points.
That face is owned by no stage:
- surface_cuts.room_cuts' grade test (surface_cuts.py ~267, drop <= CUT_GRADE x gap) runs only on room sides;
- socket_fit R2/R4 bound the bed only from above;
- abrupt_face.faces_of covers room pairs only.

Its look then falls to face_kinds' generic rules: rock by slope with no room on either side, or the dry hills' sandstone
("raw earth") where a hill room is on one side.

Seen at Fornost (MAPEDIT.329/1107, s1128h pictures). The castle bed is 20, the ruins bed 10.05 with 4.5 units between, and
the town bed 11.24 with 0 between. The ruins bed also cut 116725's south side (17.3 to 10.1 over 4 units).

Owned paths: bake/socket_bed.py (lay, beside pre()), bake/socket_fit.py, bake/abrupt_face.py, tests.

## Acceptance

- When a bed is laid, each side that meets held land at another level is checked: the drop against CUT_GRADE x the free gap.
  - A side that fits stays as today.
  - A side that does not fit becomes an owned abrupt face: owner "cliff", rock through abrupt_face's material, its
    texels carry the ABRUPT bit, and the census lists it. The surface.json sockets row records side, drop and gap as a fit
    warning, not a fail (a fail would stop the gem being drawn).
- Optional: socket_fit.ditch_part digs the dike outside the bed's rim, so no 2-unit berm stays on the lip.
- One rule for stage and verify: the release verify reads the same function.

## Validation

A rule test on the final land, for every laid, drawn gem bed: for each side meeting held land at a different level,
either the drop is <= CUT_GRADE x the free gap on the fine grid, or the side is in planes_faces `abrupt_face_sides` with an
owner and a stone family. Ratchet the violation count to 0. Then the quick gate, and one package bake with pictures of
Fornost (116642, 3373, 116704).

## Decisions and evidence

Read-only diagnosis by the Cities Icons session, 2026-11-28, on main after s1128h: one class (unowned bed-rim step) with a
material effect on top. Fornost's own data was fixed separately on feat/fornost-fixes-1128 (smaller castle with a west
slope, shorter ruins, LH.6 a rock range: the user's choices). This ticket removes the class for every gem.

## Handoff / resume

Updated: 2026-11-28
Commit: branch fix/688-bed-rim-cliffs (the pushed head; the coordinator's package bakes it)
Implemented:
- One rule, R15 (bake/socket_fit.py rim_sides()): for each side of a laid, drawn bed (its outline, `half`, in the gem's own frame) the
  nearest held land across within a cell (another drawn bed's outline at its level, or a room's plate rim at its final heights.json
  floor and tilt; not the bed's own rooms, ways in or climbs, not water or decks). A drop of STEP_MAX or more over CUT_GRADE x the
  free gap is a warning {rule R15, side, drop, gap, across, along}.
- The stage runs it on the final land (tools/planes_join.py, after post(): socket_fit.mark_rims()) and writes `rim` on the surface.json
  sockets row. It is a warning only: the gem stays drawn (ADR 0151), and the log line shows it. It runs on the final land, not in lay(),
  because the floors a bed meets are only final after the planes (pads_follow_ways(), the solve).
- Owned face: face_kinds.rim_points() turns each warned side into a band of fine points (socket_fit.rim_band(): from inside the held
  edge out across the gap, along the part that fails). point_kinds() gives its steep points ABRUPT_POINT and the stone family of
  abrupt_face.rim_material() (a read stone, else rock; never clay or the dry hills' sandstone soft rule). This holds with or without
  a room on either side, so the "open land" edge case is covered too.
- Census: abrupt_face.rim_census() makes planes_faces.json abrupt_face_sides `rims` {"gem id:side": [C, 78, drop, why, "cliff",
  family]}, counted in `kinds`/`why`. They are kept apart from `sides`, so the cover's room-pair sharp edges do not read them.
- Verify: bake/verify.py verify_gem_rims() / gem_rim_faults() recompute rim_sides() and fail on any warned side that is not an owned
  stone cliff in the census (data/count_bands.json rule `gem_rims`, 0 by construction).
- On main's baked world the rule warns: Fornost town east (8.76 over 0.5), old castle north (9.95 over 5.0, the ruins) and south (the
  town), ruins south. The other 10 beds have no warnings.
- Not done: the optional ditch berm change (socket_fit.ditch_part).
Validation: tests/test_bed_rim.py (the rule on fixtures, the owned stone face, the census, the verify) and the related suites pass;
tools/quick_gate.sh, see the hand-over report. The map-wide count needs a bake: the package bake's release verify runs `gem_rims`.
Next action: the package bake with pictures of Fornost (116642, 3373, 116704): check that the castle's west and east steps draw as rock.
Blockers / unverified:
- Only paint and ownership change: the land between two held plates is not regraded. A side that "fits" by the grade can still look
  like a step where the membrane keeps the free points near their plates.
- 116725's south (17.3 to 10.1) is not warned: its plate rim is about 2 units, so the free gap to the ruins bed is 7.5 and the grade
  holds. Its look stays the room-side rules'.
- The band starts one fine point inside the held edge, so the face's top points may paint the bed's lip as rock.

## Closing note (2026-11-29, Cities Icons)

Done: landed in s1128l (c1cd78243, socket_fit R15 rim_sides(), verify rule gem_rims at 0). Seen working in the s1128m pictures: no bare earth face between the Fornost beds and 116725 (storage/tmp/shots-s1128m/cities/116704-eyes0, -eyes90). The optional dike outside the rim was not built.
