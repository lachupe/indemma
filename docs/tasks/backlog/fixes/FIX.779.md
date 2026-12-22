---
id: "FIX.779"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
superseded_by: "FIX.796"
owner: "unassigned"
covered_by: "FIX.796"
closed: "2026-12-12"
---

# FIX.779 — Grey gap at a corner of the cave ceiling (Troll Warrens lair 6858)
## Goal and scope

In the Troll Warrens' lair (6858), a grey gap shows at a corner of the cave ceiling in first person: the background shows through
where the ceiling should close. Owned: bake/cave_shell/mesh.py (ceiling, roof_field, the cap and rim) or the draw's map/inside batches
(src/runtime/world/cave_shell_draw.gd).

## Acceptance

- No gap in a cave's ceiling in first person: the ceiling closes against the walls everywhere.

## Validation

Off-screen pictures of the same views before and after, through the laptop (the picture machine).

## Decisions and evidence

Found in the Caves session's pictures of the landed FEAT.453 A+B1 (2026-12-01); the user has seen them.
Picture: <storage>/caves/pictures-453-ab1/raw/warrens-6858-eyes-n.png (top right corner). Not yet known whether it is a hole in the baked mesh or a batch the
first-person view does not draw (HIGH, DARK).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented (with FIX.779 and FIX.780 together, one cause: a way's opening was the box of triangles it touched, nothing round it):
bake/cave_shell/ways.py opening_field() (a rounded box, corners 0.9 of its short half side, edge wandering 0.22 units), cut_shafts() by it,
and lining(): a ring of rock 1.5 units outside the opening from the floor down a storey (a way down) or from the ceiling up 3 units
(a way up), facing in, closed by a dark lid (part "lid", the dark batch) facing back toward the room.
Validation: tests/test_cave_shell_ways.py (rounded, wandering edge; lining faces in; lid faces the room); trial bake of the
Warrens, Dunland and the glacier ice cave: 0 file faults (<storage>/caves/dry779). Pictures after the package's bake.
Next action: pictures of 6858 (ceiling corner) and 6860 (stairs down) after the bake
Blockers / unverified: no picture yet

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/cave-way-shafts-779
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Covered by FIX.796 (2026-12-02)

This defect is one case of root-cause ticket FIX.796, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.796's proof must cover: when FIX.796 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Track C triage 2026-12-11

0b8d92ff8a lined the opening with rock (no void), 7d56c9f707 to shots; also covered by FIX.796; a picture of the cave mouth is left.

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): a rewrite replaced the cause. Evidence: 0b8d92ff8a opening lined with rock, no void; 7d56c9f707 to shots; covered by FIX.796.
