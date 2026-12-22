---
id: "FIX.970"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.970 — Two writers for the floor at a side a shell room shares with a room the shell does not draw (sloping_runs)
## Goal and scope

sloping_runs_smoke (an old red of the map tier) found 241 points where two rooms of Moria joined by a slope do not
meet at their side. In every pair one room is the cave shell's and the other is not (34364|34365, 38087|38090,
37925|37926). The game's relief (MapElevation side_height/corner_height) ramps the non-shell room to the midpoint;
the shell keeps its room's floor level up to the side (its stub, a level exit). Two writers for one fact.

Owned paths: src/shared/map/height/map_elevation.gd (holds_level), bake/cave_shell/mesh.py (heights; toward_open
deleted), tests/sloping_runs_smoke.gd, tests/test_cave_shell.py, docs/contracts/facts.json.

Fact and owner: new: floor.joined_side, owner src/shared/map/height/map_elevation.gd:holds_level

## Acceptance

- A room the cave shell draws (WayRules.shell_owns()) holds its level: the ground of a room beside it comes up to its
  floor at their side (side_height, corner_height), as at a street, a hall or a miniature's room.
- The shell keeps its room's floor to its side into any room it does not draw, roofed or open (toward_open() gone).
- Two shell rooms still blend their floors at their side.

## Validation

- tests/sloping_runs_smoke.gd: check_shell_level() (made-up map, both ways) and the map rounds.
- tests/test_cave_shell.py: the shell keeps its floor to its side; two shell rooms still blend.
- quick_gate, handover_check.

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator: yes to holds_level for shell rooms and toward_open deleted (over the
  first plan, a midpoint written by the shell: the drawn floor at a joined side is no one number, so the shell would
  need a Python copy of controls()/corner_height()/lift_at()).
- The old green runs of sloping_runs were on a stale map with an unreadable world: no shell was drawn.
- Left, not this fact: (a) two linked shell rooms on a steep ramp (37214|37404, 102727|102737, floors 11.5 and 9.2
  apart) step about 0.5 at their side inside the shell's own floor; (b) the rock-at-edge check: the surround's rock at
  a shell room's closed side stands at the room's floor while the shell's floor rises about 1 to meet its own wall.

## Handoff / resume

Updated: 2026-12-07
Commit: fix/shell-joined-floor 6fcc9bb3fc, landed in 9c186b2af7 (package nb1207e)
Implemented: holds_level reads the shell's rooms; toward_open deleted; rule tests; facts row
Validation: sloping_runs_smoke on 9c186b2af7: floor_steps 0 in all 6 rounds (pairs 138, ceiling_gaps 0, floating 0); red only on the
three known rock-at-edge points (37221 side 0, 34322 side 1, 41092 side 3), not this ticket's
Next action: verify in the game (a shell room beside a room it does not draw)
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 6fcc9bb3fc FIX.970 step 3; sloping_runs floor_steps 0; needs in-game verify
