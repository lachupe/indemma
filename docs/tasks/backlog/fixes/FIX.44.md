---
id: "FIX.44"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.44"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2706-2716"
closed: "2026-12-12"
---

# FIX.44 The Orkish Camp's cave walls do not reach the floor

## Current triage

Camp walls fixed, but cave-miniature/world floor-contact survey still has failures.

Evidence: ["TODO.md:2706 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2706–2716

- **FIX.44 The Orkish Camp's cave walls do not reach the floor** (F H · U H · I M · C S) *the user, live test
  2026-10-03*: from inside the Orkish Camp (#111413, a cave drawn as a miniature in Emyn-nu-Fuin) the rock walls stood
  off the floor, and the land outside showed under them. A shared side shows one room's copy of the back-to-back wall
  pair (MapWindow.update_owners()); MapRoomView.build_cave_boundary() set the pieces on lowest_hill(), the hills alone
  without the relief's lift, so Mountain Clearing's (111412) copy stood 1.42 over the camp's floor.
  **Fixed 2026-10-03** (CHANGELOG): the pieces and the spurs at their seams stand on lowest_ground() less the side's
  lift; tests/cave_wall_foot_smoke.gd holds the camp and five more rounds (111816, 108349, 108350, 112839, 117184) to
  0.1. Left: `--survey=200` still finds 55 of the map's 165 rounds of cave rooms of miniatures with a piece over a
  floor, worst 4.10 (14554), 2.99 (107264's), 2.81 (546), 2.64 (98610), 2.30 (111860's); most are class B, a
  miniature beside a world room at another height with no step or face between them (14554, 98610, 117119, ...),
  where no wall can stand on both floors. For the planned ground and height unification, not more per-piece lifts.

## Handoff / resume

### 2026-10-15, night run (night-ground, branch `night/ground`): re-measured, not changed

The fixed subcase holds: `tests/cave_wall_foot_smoke.gd` (the camp and five rounds) and `tests/ground_audit_smoke.gd`
("FIX.44: the Orkish Camp's and Mountain Clearing's cave pieces reach their own floor and the room across (class a):
worst +0.00") are green on today's main (6a41807b8).

What is left, `cave_wall_foot_smoke.gd --survey=200` on adra.xml (8 minutes): 147 rounds of the map's 147 cave rooms
of miniatures, 13,219 pieces, **51 rounds with a piece over a floor** (55 of 165 on 2026-10-03). Worst pieces now:
13.31 (at 15270's south side, round 16244 A Dank Grotto; see below), 4.36 (14565),
4.14 (14554), 4.05 (114125's and 112397's, the Smelly and Muggy caves), 2.30 (111860's, eleven rounds of the webbed
tunnels), 1.68 (546), then under 0.7. Log: /tmp/ground_cavefoot.log (not kept).

The rest stays as the record says: class B, a miniature's room beside a world room at another height with no step
or face between them, where no one wall stands on both floors; it waits for the ground and height unification
(docs/ground-unification.md), not more per-piece lifts. The 13.31 at 15270 / 16244, looked at after: The Redhorn
Pass 15270 (floor 126.31) stands 13.31 over A Dank Grotto 16244 (113.00) south of it, no way between; 15270's copy of
the side is shown and is built as a face (`side_steps` face true, ground -13.31) with its cave wall on the upper floor,
so the survey's "piece over the floor" there stands over a face of rock, not over a gap: most likely the survey's own
false positive (check_side() does not leave out a side with a face), not a fault. Not seen drawn. Kept open.

## Note 2026-11-17 (ticket housekeeping)

Legacy import; needs one look at a picture of the place before closing; pictures are not allowed at present. Status unchanged.

## Re-check 2026-11-25 (Cave systems session, cave batch 1)

On main 2c4b988e9 the Orkish Camp (111413) is a cave-shell room: its rock is the shell's own and stands on its floor all round (pictures storage/tmp/cave-all/batch1-before/sheet.png, rows 111413: play, wide, eyes0, eyes180). No code change; to shots.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Inside, the cave walls meet the floor. On the south side a flat orange apron with a rectangular hole sticks out under the rim, and in play-south the south rim shows a dark slit under it.

Look at: 16244 south side (play-north: apron below the rim; play-south: dark band under the south wall)

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.44/16244-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.44/16244-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.44/16244-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.44/16244-close.png

Capture rooms: 111413

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit 2c4b988e9; BUT stage_note: verification 2026-11-26: failed, se

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: camp walls fixed; FIX.860 commits (404e139b18, e2ad110da6) touch vacated cells; 11-26 verification failed; 111413 unverified
