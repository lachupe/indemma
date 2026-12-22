---
id: "FIX.540"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.540 — Town gates: the gate room is the gate; Tharbad north and south gates, a new Fornost south gate
## Goal and scope

The user, 2026-11-15: "the tharbad gate lacks the actual gate"; "finishing tharbad gate (or may be even gates, but we need a different
icon for the s gate or place it a bit differently there)"; "new fornost south gate". 2026-11-16, on the first try: "The tharbad gate is
supposed to take whole 2 room space. This IS the room"; "It shall take like 0.5 room gate room and 0.5 room. There 0.5's are only walls.
The gate should be right below the gate". Earlier, MAPEDIT.827 (2026-11-14): "remove this stupid black gate like thing".

Owned: the gate branch of `bake/city_ring.py` (FIX.536's ring; one owner of a town's wall).

## Acceptance

- A stone ring's gate is a gatehouse as wide as the gate room's side (the corners the ring turns at included, at most 1.3 rooms), a tower
  high (9), one room deep, centred on the middle of the gate's rooms: where the gate room and the room inward along the way are both named
  as the gate (Outside / Inside the North Gate of Tharbad) it straddles the gate between them, half in each, the other halves the ring's walls.
- A way out of the town under a room of another storey (Fornost's Under the Wall 3855 under Above the Gate 17857) is still the ring's gate.
- The old hand gatehouse prop at Outside the North Gate 11215 is gone (MAPEDIT.827, spec carried from mapedit/batch-1115 with 821 and 825).

## Validation

`tests/test_city_ring.py` (Gates: gate_rooms(), the stacked way). One `tools/preview_bake.sh --steps=sides` with captures of 11215, 11543,
11507, 11602, 3855, 3373: arch `~/mume/storage/town-gates-1115/after` (before: `.../base`). Plain quick_gate, handover_check.

## Decisions and evidence

- The gatehouse is the 12k `props/meshy-mapedits-c/Tharbad_Gate_Tower` (MAPEDIT.485, Meshy t2.5, 12,389 triangles, made 2026-11-15 from the
  user's picture; it had never landed: its branch mapedit/wire-models-1115 was not, and its pack never reached the store). The user,
  2026-11-16: "It has to be high polygon, like 12k models, taking proper space"; "And delete the 3k one": Town_Gatehouse_Mannish (2,828
  triangles, its texture halved on import) is deleted with its prop kind; its source stays in keep/meshy/urgent-town-gatehouse-mannish.
  MAPEDIT.485's hand line on Inside the North Gate is not taken: the ring stands the tower over the gate, scaled whole to the gate room.
- The south gate: with the gatehouse over the gate between 11602 and 11507 it stands in the city's south wall between the two buildings
  there; the land-side portal icons of Tharbad (MAPEDIT.100) and Fornost's city icon (FIX.308) are not changed here.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: fix/town-gates (see the hand-over message)
Implemented: plan() keeps a stacked way as the gate; lay_side() gatehouse sized to the gate room, centred on the gate's rooms; gate_rooms().
Validation: preview PASSED, captures judged against the user's words (Tharbad north and south, Fornost south).
Next action: the user's look; a ~12k stone gatehouse model if the user says yes.
Blockers / unverified: the props step (11215's hand prop removal) is not previewable; it comes with the landing bake.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Tharbad south 11602: the gatehouse is drawn half-transparent, stands a room inside the town and runs into the roof of the house behind it; the ring on the room's south side is closed by a pale kit wall between two grey ring pieces, so there is no gate in the ring at all. Tharbad north 11215: the tower stands in the ring, but a dark upright leaf still stands at the tower's face towards the room (the 'black gate like thing') and two pale kit wall stubs stand at the room's outer end. Fornost south 3855: tower sits on the gate room in the ring line, but a pale kit door wall with a door leaf stands on the gate room's north side and the neighbour house's roof cuts into the tower's east side.

Look at: 11602-play.png (ghost tower and roof at top centre, pale wall in the ring at bottom centre), 11602-wide.png; 11215-playE.png (dark leaf between the room and the tower, pale stubs on the left); 3855-play.png (door wall north of the tower, roof on the right).

Pictures:

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Tharbad south 11602 as before: the gatehouse stands one room inside the town, its back against the house roof behind, while the gate room itself is an empty paved room with a room-wide open hole in the ring. Fornost south 3855: the house roof north of the gate still cuts into the tower, and a ring spur runs out southwards west of the gate. Tharbad north 11215 looks right now (tower in the ring, no dark leaf), only small gaps between the two flank walls and the tower.

Look at: 11602 south side (11602-play.png, 11602-wide.png); 3855 north side (3855-playE.png)

Pictures:

## Verification 2026-11-17: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Tharbad 11602 (11602-play.png) and 3855 (3855-play.png): the gatehouse is drawn see-through and does not close the wall; open paving runs past it between the gatehouse and the wall ends on both sides at 11602 and on the west side at 3855, where the west wall also stands one row back, so the flanks are not 'only walls'. Fornost 3902 is see-through too in 3902-playE.png and 3902-eyes0.png shows a house wall with an arch under a hip roof, not a gate; no picture shows any of the three gates solid from outside (only Tharbad's north gate far off in 11602-wide.png, in the wall line). Pictures: storage/ticket-shots/1117-m1115bb.

Pictures:

## Decision 2026-11-17: no gatehouse but at Tharbad north

The user (2026-11-17, ~00:40, via the coordinator, on Tharbad's south gate picture): "Just get rid of the gate for south gate. And get rid of
the gate for any other city that fails. We need a better gate or something. If it works for the N gate - thats about enough."

Done on fix/towns-shots: bake/city_ring.py GATEHOUSE_KEPT = {11215}: the gatehouse stands only at Tharbad's north gate. Every other gate of
the ring is the opening alone (GATE's width), the ring's wall running up to it on both sides. The better gate: FEAT.304
(model request `building:town-gate-ring`).


## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> I wanted at least tbad north one, but none of the gates has it

Pipeline 2026-12-01 (ticket cleanup): branch fix/towns-shots gone (2026-12-01); back to the open pool.

## Decision 2026-12-11: closed, FEAT.304 owns the gate

The user, 2026-12-11 (trackc-decide-1211): close; the better gate is FEAT.304. The code keeps the gatehouse at Tharbad north 11215 only (`GATEHOUSE_KEPT`, tests/test_city_ring.py); every other gate is the opening alone. The 2026-11-17 acceptance remark "I wanted at least tbad north one, but none of the gates has it" is carried to FEAT.304 as a check: Tharbad north's gatehouse must show solid in its picture check.
