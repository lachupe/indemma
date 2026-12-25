---
id: "FEAT.349"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.349 — Sockets step 2b: away gems get their own bed plate and an approach per entering room
## Goal and scope

Step S1b of the socket design: a gem whose rooms all stand **away** from it gets **its own bed plate** (a bed with no
room), and each entering room an approach ending at its door point. Rooms at different floors are allowed: the bed
is at the lowest walked way in, higher ways come down by the stair rule or list as climbs. Today such a gem rides on
the first away room's plate and is refused when the floors differ (`bake/socket_bed.py:215-250`).
Plan: design section "S1 made concrete" (C.beds after the bridges' precedent; corridor ends; portal sides; carrier
branch deleted; `carrier` kept as the drawing room). Rides with MAPEDIT.1089 (S2, the camp from kit) in ONE landing bake.

## Acceptance

- An away gem's bed is its own flat socket plate; the entering rooms' plates are as without the gem.
- One corridor per entering room ends within 1 unit of its door point, at the bed's level; a higher room gets stairs
  or a listed climb, and the gem is still drawn.
- Sides named in the table get no portal face.
- A failed gem (unlay) leaves no bed plate, record or pair behind.

## Validation

Rule tests on `sb.synthetic` fixtures (test_socket_bed.py OwnPlate, Approach, Unlay; see the design), then plain
`tools/quick_gate.sh`; the landing bake with MAPEDIT.1089.

## Decisions and evidence

Design: [docs/tasks/sockets/design.md](../../sockets/design.md) (v2 with the user's answers of 2026-11-20, section
"S1 made concrete" by Fable, 2026-11-21). Parent: FEAT.287 (step 1, done).

## Handoff / resume

Updated: 2026-11-21 CET
Commit: see `git log` on feat/sockets-s1 (FEAT.349: away gems' own bed plate)
Implemented: `socket_bed.lay()` gives an all-away gem its own bed (`C.beds` pseudo room, id `bed_id()` = -(crc32 % 2**31) - 1,
`surface_plates.bed_plate()` socket plate) at the lowest walked compass way in; the carrier branch is deleted, the row keeps
`carrier` (the `main` exit's room, else the first entering room) plus `bed` and `approaches` (door points: the enclosure's gate, else
the table entry's `at`, else the side's middle). `corridor()` ends a way at the door (`ends`, END_INSIDE 1 unit inside the rim).
`entered_sides()` takes table sides out of `C.portal_sides` before the plates (for gems passing pre()). `unlay()` removes the bed plate,
record and pairs. Beds merged where bridges are: walked_pairs, C.plates, planes_region, room_planes, land_features, surface_paint;
surface.json `plates` leaves the bed out (the row carries it). Game side unchanged (GemStand reads `carrier`, `centre`, `level`).
Validation: rule tests OwnPlate, Approach, Unlay (tests/test_socket_bed.py) and the touched modules' tests, local; no gate, no bake.
Next action: MAPEDIT.1089 (the gem row), then `tools/quick_gate.sh` and the one landing bake.
Blockers / unverified: the planes stage (planes_region) with a bed in a real window is untested; a stair on a bed way is not seen by
side_land.walked_ways() (map edges only), so no built steps there; portal sides stay out if a gem is unlaid after the corridors (R6);
corridors.bin rows carry the negative bed id.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: d49ee0689 (2026-11-21) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-21: d49ee0689 (old history, came over with the import aed458f614 of 2026-12-01). MAPEDIT.1089 (the gem row it waited for) is done and the bakes have run; "next: the one landing bake" is over. Open: an independent review and the named check (tests/test_socket_bed.py).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
