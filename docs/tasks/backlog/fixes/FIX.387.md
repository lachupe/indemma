---
id: "FIX.387"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.387 — MAPEDIT.270: the way down in the Tree House 1983 flickers; its arrow stands alone and the drop to 1982 is 2.3
Superseded 2026-11-29 by MAPEDIT.270 (the same request: the Tree House 1983 way down); the findings below stay as evidence; the track is FEAT.272 (S1 re-checks the climb).

## Goal and scope

MAPEDIT.270 (the user, 2026-10-31, viewing In a Tree House 1983): "exit down is flickering". Found by the e3-shire batch
(2026-11-07), not a geometry edit: the picture of 1983 (`world_capture --view=house:1983:orbit:0:0.6:14`) shows the room
with a lone "↓" arrow (SteadyLabel, `MapRoomView.way_arrow()`, 18 px, outlined, billboarded) standing on the plank floor
at the south edge and no flight; the lower room 1982 An Ancient Tree shows only the "↑" arrow and a rough ramp toward its
south neighbour, no flight toward 1983. The way is a non-stacked down (1983 at (111,-83), 1982 one cell south), floors
5.996 and 3.723 in the bake of 2026-11-07: a 2.3 drop in one cell, and 1982 stands 1.8 under its south neighbour 1981
(5.476), so the clearing is a pit. Likely causes, to test in this order: (1) the arrow label's quad lies at the plank
floor's height and its outline z-fights the floor (every up/down arrow is placed by `WayBuilder.build()`, which returns
its position); (2) the way's pieces (WayBuilder) are built for 1983's down and 1982's up and overlap or are skipped
(decisions: ONE narrow flight in the lower room, the upper room only an arrow; here the lower room draws none, an
arrow-only way is a defect). A still cannot show a flicker: reproduce with two captures a frame apart or a probe of the
arrow's global height against `GroundHeight.in_room()`.

## Acceptance

- The down way of 1983 does not flicker (the arrow clear of the floor or drawn without depth fighting).
- The way is a CLIMB, not a stair flight: both rooms carry the exit flag CLIMB (1983 down, 1982 up; ground_ways maps it to a ladder) and 1982's words say "Wooden beams have been attached to the trunk, allowing one to climb upwards". 1982 draws the climb (beams on the trunk) toward 1983 across the 2.3 drop, or a stated reason why not; no narrow stair flight.
- No new check keyed to this room; a rule check for an arrow label sunk in a floor if (1) is the cause.

## Validation

Captures of 1983 and 1982 before/after; `tools/quick_gate.sh` with the way smokes (`ways_ends_smoke`, `way_stairs_smoke`
by their names in docs/manual/tests-and-gates.md).

## Decisions and evidence

Added 2026-11-07 (e3-shire round 2): the way is a climb (exit flag CLIMB, 'wooden beams attached to the trunk'), so the way smokes to run are the climb/ladder ones, not the stair ones.

Evidence: MAPEDIT.270 (docs/tasks/backlog/mapedits/MAPEDIT.270.md); batch e3-shire pictures in
`../storage/e3/before/house.png` and `tree.png` on the desktop; heights from `data/world/heights.json` rooms 1983, 1982,
1981, 17882.

## Handoff / resume

Updated: 2026-11-07
Commit: on branch mapedit/1107-e3-shire
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing (ticket filed with the findings)
Validation: not run
Next action: reproduce the flicker, then fix at the source
Blockers / unverified: cause not proven; stills only

Epic: FEAT.272 (exits down and up), 2026-11-17
