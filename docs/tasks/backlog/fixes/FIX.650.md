---
id: "FIX.650"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "74d5415af23f 2026-12-17"
proven: "92509267f451 2026-12-17 big_places_smoke"
closed: "2026-12-17"
---

# FIX.650 — The tower's way down into Moria and Moria's way up out to it not paired both ways at 38942 (big_places_smoke)
## Goal and scope

Durin's Tower (mume:9991446) and Beneath the Tower (mume:12779453, in Moria): the tower's way down should be the way into Moria and Moria's way up the way out to the tower, both ways. On the s1125s map the way down reads {space: space:moria, member: 38942} and the way up reads {} (no door).

## Acceptance

- layout.way_door() pairs both ways: down into Moria at Beneath the Tower, up out to the tower's space.
- The KNOWN FIX.650 line in big_places_smoke is gone and the `check` is hard again.

## Validation

Godot smoke `big_places_smoke` (tests/run_all.sh --out=DIR big_places_smoke): the KNOWN FIX.650 line gone, then the check made hard again (drop its entry from the smoke's known list, or restore the `check`).

## Decisions and evidence

Red in the s1125s gate (new map nazgum-faine 2026-11-25; storage/tmp/indemma-gate-795396); not known on main (the gate ran this smoke only because the map touched data). The member 38942 is not Beneath the Tower: the way down leads to another Moria room on this map, or the room keys moved. Made report-only on 2026-11-25 (the user: exact checks that block landings become warnings).

## Handoff / resume

Updated: 2026-12-17 (Europe)
Commit: fix/650-tower-way-pair-1217
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the smoke's pairing check is hard again, on the current rule (the KNOWN line gone)
Validation: big_places_smoke ok on the branch (world pack of main c52e8a20d8)
Next action: land

Blockers / unverified: none

## Cause 2026-12-17 (old-bugs batch 10)

Not a layout bug: the smoke's expectation went stale.
- 38942 IS Beneath the Tower (data/map/rooms/038.txt: `room mume:12779453`, `id 38942`, up to 38004, down to 38941), so the way down
  {space:moria, member 38942} was right all along; the ticket's "38942 is not Beneath the Tower" was a misreading.
- The way up read {} because Durin's Tower 38004 has had no instance since FIX.627 (the user, 2026-11-24: the tower drawn inside its own
  model on the summit): the hand place puts 38004 in the world ("Undo: drop this line and put back the instance space:durin-s-tower").
  SpaceDoors records the ways up and down INTO a place from a room outside it (bake/layout_py/space_doors.py place_side_doors()), so a
  way up out of Moria into the world is no place's door. The smoke still expected the tower's old instance.
- Fix: the check is hard again and asks for the door the tower's frame calls for: none when the tower stands in the world, the tower's
  place and room when it has one; the way down into Moria at Beneath the Tower and the exits both ways as before.
