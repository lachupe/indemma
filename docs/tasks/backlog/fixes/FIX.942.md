---
id: "FIX.942"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "82e2eb8fe8f6 2026-12-05"
stage: "shots"
prove_by: "vertical_entrance_smoke,test_way_supports.py,test_cave_shell_ways.py"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.942 — A vertical space seated with its entrance's way past its cell claims the ways meet (vertical_entrance_smoke red)
## Goal and scope

vertical_entrance_smoke red on main since the wide11bake landing (dedc11603): "Every space whose ways meet has them at one
point: [space:an-underwater-tunnel 0.450, space:underground-lake 0.116]". The baked way records (ways.json.gz) now stand the
entrance's way back past its cell's edge: 98609's at [0.0, 8.45] (placed_by shell) and 113650's at [0.0, 8.35] (placed_by
well, shell_rule), a cell half being 8.0. Storeys.entrance_reach() clamps the way to the entrance's rectangle, so
place_vertical() stands the storey 0.45 / 0.35 off the anchor's way and still records `ways_meet`. The clamp is old
(2026-12-01 import); the records changed with the wide11bake release bake (no commit in c04bc1109..dedc11603 changes the
shell's way rule; the bake inputs did). The old world pack is no longer in the store, so the earlier spot was not compared.

Fact and owner: way.vertical (the way records); the seat, Storeys.place_vertical() / entrance_reach().

## Acceptance

- A space whose ways meet has them at one point, whatever spot the records give the way back; vertical_entrance_smoke
  passes.

## Decisions and evidence

Probe (`<storage>/main-reds-1205/ve_probe.txt`): both spaces miniature, scale 1, reach (0, 8.0) clamped from 8.45 / 8.35.
Proposed: entrance_reach() takes the way's spot unclamped (storey_fit() already checks the cells with that reach and falls
back to the middle where it does not fit). Trial with that one line (the `clampf()` dropped): vertical_entrance_smoke passes
(`<storage>/main-reds-1205/ve_probe_noclamp.log`). NEEDS BAKE
(src/shared/ is a bake input), so not done in the main-reds batch.

Decision (Blue Mountains, 2026-12-05, the Coordinator's ask "decide which is wrong: the clamp, or the bake placing a way past half a
cell (a way should stand inside its room)"): the bake is wrong; a way stands inside its own room. Census over c55264ec7's records: 6
ends past half a cell, 5 of them seated by the cave shell (98609 up, 113650 up, 118450 up, 17668 up, and 120017 down that follows
17668's) plus one way over the ground (37914, which runs across its side by nature, not a way standing in a room). The shell's seat
(bake/cave_shell/ways.py seat_ups()) walks a way up along the hollow where it deepens, and lean_back() along its support's normal; both
went past the room's line where the hollow runs on into the room beside. Rule: in_room() bounds both moves to the room (the middle within
half a cell less half the way's narrower side). 17668 and 120017 are two of piece_into_neighbour's six; expect them to clear too. The
game then reads the spot as it is: entrance_reach()'s clamp removed (it hid the bake's way past its room and claimed the ways met).
Contract: tests/test_way_supports.py WaysStandInTheirRoom (every placed end inside its room, over data/world: red on c55264ec7's
records, the five above, until the bake); tests/test_cave_shell_ways.py SeatKeepsInRoom (fails without in_room()).

## Handoff / resume

Updated: 2026-12-05
Commit: fix/way-inside-room-942
Implemented: in_room() bounds the shell's seat and lean; entrance_reach() reads the spot unclamped.
Validation: test_cave_shell_ways, test_way_supports (world check red until the bake, by design).
Next action: rides wide15bake; after it, WaysStandInTheirRoom and vertical_entrance_smoke green, piece_into_neighbour re-counted.
Blockers / unverified: needs a bake.
