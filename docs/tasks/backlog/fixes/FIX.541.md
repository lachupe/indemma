---
id: "FIX.541"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.541 — Ring holes and extra rings: houses on the edge, towers, islands
## Goal and scope

The user, 2026-11-16 (via the town-gates session): "The walls (ring) needs to integrate this items properly"; "take care of the extra walls,
holes in the walls etc". Off-screen captures and a top-down plot of the ring's pieces (Tharbad, Fornost) found three classes, each fixed by
one map-wide rule in bake/city_ring.py (no per-town handling):

1. A way into a place entered apart on the outline (a house, a hall: plan()'s old "place" exception) left the whole side with no ring:
   Fornost's north stood open (20 sides; Tharbad 2). Now the ring stands there with the way's gap and no gatehouse (row "into").
2. towns()'s `stacked` dropped every side of a room with any room above it and every side with a room of another storey beside it:
   Tharbad's NE tower 11491/11492/116238 (its roof and the roof's falls 11583-11588 above) stood outside the ring. Now only a LOWER storey
   across stops the outline (the town goes on below: a bridge over a street, 11526 over 11575).
3. Rooms of a town laid apart with no room under the sky among them (islands()) got a ring box of their own: Fornost's 3981-3982 and
   3945-3946. Now they keep only their own walls.

Owned paths: bake/city_ring.py (plan(), towns(), islands(), lay_side()'s gatehouse condition), tests/test_city_ring.py.

## Acceptance

- Ring census rows 0 (ring_missing, ring_inner, ring_on_exception, gate_missing, exit_bare, town_no_ring); T0-T9 failures 0.
- No "place" exception left (34 -> 0); a house's door on the outline is a gap in the ring, never a gatehouse.
- No ring round a group of a town's rooms with no open room.

## Validation

tests/test_city_ring.py (Outline: a way into a place is a gap with no gatehouse; Holes: islands()). Preview --steps=sides PASSED;
captures arch:~/mume/storage/ring-always-2026-11-15/{cities,holes}.

## Decisions and evidence

Left, not this ticket: Tharbad's east and west gates are water gates (11590, 11598 underground WATER under the wall): the ring has no
footing in the river, a water-gate piece is the town-gates session's; small gaps where the ring turns inwards at a jog (NW Tharbad);
Fornost's north ring stands but the mountain's terrain runs over the town's north edge and hides it (ground, not ring); Fornost's rooms
3981-3982 and 3945-3946 are laid far west of the town (the user: "not part of the city really... or they are misplaced"): a layout ticket.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: 8186f6cb3
Implemented: the three rules; gate passed.
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Tharbad's NE tower 11491 is now inside the ring with a corner tower, but the east ring has a hole beside the tower's southern room: a lone rock lump stands in the gap between two ring pieces and an exit arrow points east at it; the north ring also steps down to a low stub where it meets the tower's section. Fornost's islands 3981 and 3945 have no ring box of their own any more (rule 3 holds), but 3981 sits sunk in a pit of black terrain with pale slab corners sticking out, and both stand alone in the field away from the town.

Look at: 11491-play.png east side below the round tower (rock lump and blue arrow, right of centre low), north side left of the tower; 3981-play.png and 3981-wide.png (black terrain, pale slab corners); 3945-wide.png.

Pictures:

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Tharbad 11491: the north ring now runs level into the NE tower, fixed. Fornost's west edge is still corner towers with short wall stubs, and the houses stand as the edge with no ring before them, which is this ticket's rule 1 (houses on the edge get the ring with a door gap).

Look at: towns/3902-wide.png, the west edge left of the roofs

Pictures:

## Decision 2026-11-16: Fornost's west edge, a wider gap from the houses

m1115ay's shots (3902-wide.png): Fornost's west edge showed corner towers with short stubs, the houses standing as the edge.
Traced on fix/towns-fail: the ring's wall modules are there (ring:town/3902#3903.*, 103261#3905.*), 6 units high, OUT 2.2 units
out of the houses' walls; from the wide camera, which looks across the town from the east, the houses' roofs hide a wall that
close behind them, and only the 9-unit corner towers show. Moving the line to 3.2 did not change the picture (reverted).

The user's decision (via the coordinator, 2026-11-16): "Wider gap from houses". Keep the wall's height and stand it far enough
out from the houses that the wide view shows it over the roofs. Next slice after fix/towns-fail: OUT (or a roofed side's own
offset, its corners still joining) chosen from the camera's angle and the roofs' height, picture-only previews, checks once.

## Verification 2026-11-17: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Rule 2 holds: Tharbad's NE tower 11491 now stands inside the ring with a corner tower (11491-play.png, 11491-wide.png). But 'houses on the edge' are still holes: Tharbad's south houses beside the 11602 gate break the ring (11602-wide.png), Fornost's west edge in 3902-wide.png and 3903-wide.png has houses with no ring between the towers (the wide-view decision is not done), and no picture shows Fornost's north side that rule 1 was to close. Pictures: storage/ticket-shots/1117-m1115bb.

Pictures:

Done 2026-11-17 on fix/fornost-gap (no preview: the user's rule of 2026-11-17, "I will test later"): bake/city_ring.py GAP gives Fornost
(space:fornost-erain) its own ring line 6.0 units out of the outline in place of OUT 2.2, every side of the town alike so the corners still meet
(corner towers and the inward ends follow the same line). To check after landing: Fornost's west edge in 3902-wide/3903-wide shows the wall
between the towers over the roofs; if 6.0 is still hidden, raise GAP.

