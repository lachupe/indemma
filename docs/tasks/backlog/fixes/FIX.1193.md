---
id: "FIX.1193"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_way_pieces: no way lacks an opening piece, no side is open without a way, the opening is at least the way's width"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1193 — An exit the map shows opens its side: nothing drawn across it, a miniature's side to the world has no wall, the opening is at least the way's width
## Goal and scope

Request: The user, 2026-12-16: "The miniatures and city kit all together seems to provide a lot of issues" and "exits down and doors".
Reports since 2026-12-08 (verbatim): "9209 should not draw any walls for open exit at all. This should be almost default rule for
miniatures open exit to the big world side" (MAPEDIT.1403), "exit west ... both do not cover the opening ion the cave. They should be wider"
(MAPEDIT.1405, 6919), "exit out of the cave is full solid, there should be opening out" (MAPEDIT.1417, 986), "no exit north. its fully
sealed" (MAPEDIT.1419, 1021), "exit south is completelly NOT drawn, even though it is there" (MAPEDIT.1402, 9211), "What is it with the exit
west? WHy is there no opening or something?" (MAPEDIT.1432, 5606).
Outcome: Every exit the map has is an opening in its side (door, arch, mouth or cut) at least the way's width, with nothing drawn across it; a
miniature's side toward the world draws no wall over an open exit; a side with no exit shows a blocker, never a bare gap (FIX.375).
Depends on: FIX.794 D4, FIX.793 S3/S4 (stretch owner), FIX.1041, FIX.1093, FIX.1173, FIX.375.
Constraints: ADR 0212 (one fact, one writer); tests guard the rule over any map.

Fact and owner: to look up (tools/facts.py who) when work starts; a new row if none.

## Acceptance

- A census over the release world: ways with no opening piece = 0, sides open without a way = 0.
- A way on a miniature's side toward the world has no wall piece over it.
- The opening is at least the way's width (cave mouths included).
- The user's rooms in the covers table show the opening.

## Validation

The census named in the acceptance as a rule test; pictures of the covered rooms after the bake.

Named checks: tests/test_way_pieces.py asserts that no way lacks an opening piece, no side is open without a way, and the opening is at least the way's width.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from a ticket analysis (<storage>/ticket-analysis-1216/clusters.md, its class table names every covered ticket with the user's words). Duplicate check: task_index.py find on about 20 phrasings, hits only the covered tickets.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: refine (indemma-refine) and find the drawer that writes the fault
Blockers / unverified: none

## Capture

Capture rooms: 9209, 6919, 986, 1021, 9211, 5606
Look from the west at the opening of 6919 and 5606, from the north at 1021 and from the south at 9211.

## Map-edit package 2026-12-21

Rooms for the acceptance:
- 15690 south (MAPEDIT.1389; add this room): "Still too small, exit is there, but it's like 0.5 of the doorway"
- 9211 south (MAPEDIT.1402): "exit south is completelly NOT drawn, even though it is there."
- 9093 north (MAPEDIT.1403): "9209 should not draw any walls for open exit at all. This should be almost default rule for miniatures open exit to the big world side"
A measured cause for "smaller than its way": 76 ways into caves are drawn as a `knob`, a rock 5.2 wide and 3.6 high with an opening 1 wide and 1.9 high, while the way's row says 2.0 x 3.65. Read: KNOB_MOST at `src/runtime/rooms/cave_mouth.gd:187`. Two of them (MAPEDIT.1005, 937) are enlarged by hand in the map-edit package of 2026-12-21.
Acceptance: a knob's opening is at least as wide and high as a body, and no leaf is larger than the rock it closes.

Capture lines: `mouth:15690:side:south`, `m1402:9211:side:south`, `m1403:9093:side:north`

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3. Open: side_compose.py:1111 lays a course at every open way of a miniature (about 200 doorless ways), and way_object.gd:277 hangs a full-size leaf at a small cave hole (35 of 76). 9211 south is drawn in the data. 15690 north needs a picture.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Release-world census and pictures never done.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
