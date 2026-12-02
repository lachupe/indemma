---
id: "FIX.764"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "377bc658d644 2026-12-02"
stage: "user"
branch: "fix/plate-101676-764"
stage_note: "forced to the user without verifier pictures by the user, 2026-12-02: \"Please, force this.\" (the tickets waiting for a screenshot)"
---

# FIX.764 — Map tier: ways up and down reds (ways_toward 60837, door_ways_down 12926 trapdoor, height_invariants plate 101676, ceilings door leaves over the floor)
## Goal and scope

Red on main in the map tier (FIX.746). Owner: block B10 (ways up and down).

- ways_toward_smoke: "The stairwells to a room beside run toward it: away [60837 down]".
- door_ways_down_smoke: "12926's trapdoor opens" fails.
- height_invariants_smoke: "every plate's floor reads exactly at its centre: 1 off of 18589 [[0.906, 101676]]".
- ceilings_smoke: door leaves standing over the floor ("34286 DoorLeaf at 0.26", 34302 0.25, 750 0.35; DoorLeaf/DoorHeap,
  the cave shell's rubble door, 8c99438ce "seated on the real floor"; block B1 if the shell's floor is the cause).
- stairs_smoke is FIX.725 (ways in tunnels reach about 5, not a storey).

## Acceptance

- each named smoke green. No ratchet ceiling raised; a check that turns out to assert map state is removed or made a warning (AGENTS.md
  principle 2), not re-recorded.

## Validation

`tests/run_all.sh --no-cache NAME_smoke ...` for the smokes named above.

## Decisions and evidence

Logs: `stab/map-main/` and `stab/map-main2/` in the scratch folder (SCRATCH, machine.conf) (NAME.log), main 8aab442da, 2026-12-01, found by FIX.746.

## Handoff / resume

Updated: 2026-12-02 CET (branch fix/way-reds-764)
Implemented: 60837's way turned toward its room beside in the bake (bake/vertical_ways.py turned_toward(), rule test); 12926's smoke finds
the hidden trapdoor before opening it (door_ways_down_smoke green on the branch).
Validation: door_ways_down_smoke passed; tests/test_cave_shell_ways.py and the shell/ways Python tests passed; see the commit's gate.
Next action: after the release bake, ways_toward_smoke should be green (NEEDS BAKE). Still red, causes below: the plate of 101676 (bake,
miniature floors on one rectangle) and ceilings (a) (bake, the shell ground at a hidden door's foot; after FIX.725 lands, same function).
Blockers / unverified: ways_toward_smoke green only after a bake; 60837's turned flight not looked at in a picture.

## Findings (fix/way-reds-764, 2026-12-02)

- height_invariants_smoke, plate 101676 (A Crude Watchtower, up from 101674 Entering a Damp Chamber, a miniature): the two rooms are laid
  on ONE rectangle (heights.json core [6730, 6734, 2098, 2100] for both; overlaps [101676, 101674]), 101676 lifted off its land (stand
  11.45, level 10.23) but its land floor kept its own plane, 9.38, while its partner's is 10.44. The field under both reads 10.44, so the
  plate of the overlap's "winner" is off by 1.05. Every other lifted room sharing a rectangle (59 of 60 with a `stand`: 6562/6563,
  17767-17771, 18107/18108...) has its partner's land floor. Cause in the bake (bake/miniature_levels.py: a lifted room keeps its plane
  as its floor, the partner on the same rect is floored at the space's level): needs a bake to show. Not fixed in this branch.
- ceilings_smoke (a), door leaves over the floor (34286 west, 34302 south, 750 east at 0.25-0.35): all three are HIDDEN rock doors between
  cave shell rooms (edges.json doors: leaf boulder, walled cave), drawn as CaveRubble, whose foot is CaveRubble.lowest_floor() (the shell's
  own floor, CaveRoomField.floor_at(), across the opening) less SINK 0.9. A hidden way is no walking line in the shell bake
  (bake/cave_shell/field.py `secret_lines`: "rock here"), so the shell's ground rises to the wall's foot there (mesh.floor_field() FOOT_RISE),
  about 1.2 over the room's floor; the smoke reads the room's own floor (GroundHeight.in_room(), which knows no shell field). The rubble
  stands on what is drawn. Same class as FIX.725's (the ground rising at a wall's foot under a way): the ground should lie level at every
  door's threshold, hidden ones too (as stands_flat() for hidden ways), in bake/cave_shell/mesh.py beside FIX.725's unlanded change
  (fix/stairs-lift-725): left to land after it, needs a bake to show.
- ceilings_smoke (b), not in this ticket's list, found 2026-12-02 by the coordinator: "Round 37246 the hall's rooms share one ceiling, its
  crown over the hall's middle alone: rooms 13 ... crowned 13" and "Round 9242 ... rooms 0 ... hall_rooms 0". Not the same cause as (a);
  not looked into here.
- ways_toward_smoke, 60837 down: the way is the bake's (placed_by "bake", CaveShellFile.way_spot(): at [-2.4, 6.8], facing 270), and the
  game keeps a baked way as placed (RoomLayout.placed_own() turns only its own: `by != "bake"`), so FIX.292's turn toward the room beside
  (60835, diagonal, run_toward -5.5) never applied. The bake's copy of the rules (bake/vertical_ways.py shell_anchor()) lacked the turn.
  FIXED at the source: vertical_ways.turned_toward() (the run_toward() mirror) in shell_anchor(), the one place the shell's cut and the
  census read; rule test tests/test_cave_shell_ways.py test_a_way_to_a_room_beside_runs_toward_it (red before: ladder up to (9, 11)).
  60837's anchor turns to facing 90 (checked on the anchor). Needs the release bake to show (cave_shell.bin `ways`).
- door_ways_down_smoke, "12926's trapdoor opens": no Hatch_down is built because the trapdoor is a hidden secret not found (edges.json
  doors["12926:down"] hidden; RoomExits.hidden_hatch(), MAPEDIT.1239 / ADR 0039, 2026-11-26, newer than this check of FIX.430's). The
  smoke now has the character find it first (catalogue.discovery.learn()), as one who opens it has. FIX.430 has no open branch; its look
  question (the slab, 2026-11-27 verification) stays FIX.430's.
- ceilings (a) measured: the shell floor over the room's floor at the leaf's middle: 34286 1.47, 34302 2.32, 750 1.38 (CaveRoomField.floor_at()).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/way-reds-764
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Findings (fix/plate-101676-764, 2026-12-02)

- Plate 101676 confirmed and its class measured: 9 rectangles in heights.json hold a room on its ground and a room lifted off it (or dug under
  it) with two floors (101674/101676 0.60, 15690/96013, 18761/18762, 78443/79965, 78448/78449, 110974/110976, 110975/110999, 118091/118094,
  118092/118093); only 101676 shows in the smoke because in the others the overlap's loser is the lifted room. Cause as found: bake/
  miniature_levels.py floors only a room on its ground; a lifted room keeps its plane as its floor, though the fine field stamps one floor
  under one rectangle. FIXED at the source: miniature_levels.one_land() (rects from tools/room_planes.py solve()): a lifted room sharing its
  rectangle with a room on its ground (or a land room) takes that room's floor and keeps where it stands (its stand, else its plane written
  as its stand). Rule tests tests/test_miniature_levels.py test_rooms_on_one_rectangle_have_one_land_floor,
  test_a_lifted_room_on_a_land_rooms_rectangle_takes_its_floor (red before). Needs the release bake to show in height_invariants_smoke.
