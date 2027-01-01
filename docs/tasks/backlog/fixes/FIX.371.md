---
id: "FIX.371"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
landed: "624ae509c11d 2026-12-20"
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "1c4a0d0ef8", "verdict": "hold", "check": ["test_long_climb_ramp.py"], "source": "storage/verify-queue/review-repaired-1225.md", "holders": ["indemma-reviewer-1225"], "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification"]
stage: "in-progress"
branch: "fix/long-climbs-0101"
worktree: "mume3d-bf-2505"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2505", "branch": "fix/long-climbs-0101", "started": "2027-01-01T19:46:50Z"}
---

# FIX.371 — Long climb ways (33 units, Below a Ledge 8551 up to 8563) drawn as a spiky cliff with a stair: needs a believable ramp or switchback
## Goal and scope

The user, 2026-11-04: Below a Ledge 8551 "totally broken", "the up exit is totally unbelievable": a tall cliff of sharp triangular rock fins with a stair. Evidence: ../storage/borders-p1/triage-look-1.md (2026-11-04, the user's look at bake 3 of feat/borders-p1; land identical to main, so pre-existing).

Where: 8551 Below a Ledge (floor 100.74) and 8563 Dark Valley (67.67), one cell, a climb way of 33 units; faces nR1eC3sR3wR3; relief_land.py round-4 fins.

Wanted: A climb way spanning more than about 8 units between floors gets a believable ramp or switchback over at least 3 cells, the land eased to it, the face height capped and no fins on the climb's cells. A rule for all long climbs, not this pair. The Dark Valley's dip itself is fine (the user).

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: a new test: test_long_climb_ramp.py (to be written by the fix: a climb way spanning more than 8 units between floors has a ramp or switchback over at least 3 cells, face height capped, no fins on its cells).

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

Epic: FEAT.272 (exits down and up), 2026-11-17

## State 2026-12-17 (old-bugs worker): still open, LARGE

Checked on main 98c7caa8ee's shipped world:
- heights.json: 8551 Below a Ledge floor 103.26 (faces nR1eR3sR3wR3), 8563 Dark Valley floor 75.56 (nC3eR1sR1wR1): 27.7 units in
  one diagonal step (unstacked_ups.json: touching, 1.03 cells, bearing S); steps.json pairs the two with a cut on 8551 north.
- ways.json.gz ends: both ends are `way: ladder`, `branch: ground`, held to a land face (`support.kind: face`): one tall ladder up
  the face; the way's profile drops about 19 units in one sample.
- The words: 8551 "There seems to be a small path leading up towards it" (the cliff); 8563 names no climb. So ADR 0408 (a ladder or
  climb named in the words stays that kind) does not bind this way: its words name a path, which the wanted ramp honours.
Not done anywhere on main: no rule turns a long way between two floors (over about 8 units) into a ramp or switchback over three
or more cells with the land eased to it, and relief_land's fins are not kept off such a way's cells. That is a new stage across
the way bake (bake/ways), the land (relief/landform) and the faces, a rule for all long ways, not one pair.
The rule already has an owner and a plan, so no new FEAT.272 design: FEAT.186 (open) is "a horizontal exit that climbs or
drops several storeys ... draw it as a switchback or ladder trail" as a rule by steepness and words (trail, path, stairs,
ladder, ledge), and docs/tasks/mountains/WAYS-VARIETY.md's "switchback path" row ("steps steeper than ~0.7 on a long
run | procedural: reuse the ledge lane planner (`ledge_course`)") names how: extend bake/ways/ledge_course.py's
ledge_course() for such a way. 8551-8563 is one case of FEAT.186's rule; this ticket stays open as its check (a picture
of 8551 looking south shows a path down, not one tall ladder), and is fixed when FEAT.186 is built.

## Capture

Capture rooms: 8551, 8563
Look from the south at the climb from Below a Ledge up to the Dark Valley.

## Fixed at the source, 2026-12-20 (fix/371 worker)

Commit: 39cc6ab5fc on claude/fix-371-long-climb-9b8e18.
The rule: bake/ways/ground_piece.py choose(): a ground way's face taller than a ladder climbs (ladder_most(), way_shapes.json
`ladder_most_storeys` 1.75, about 8 units) is a ledge, the zigzag lanes ledge_course plans up the face (at most LANE_GRADE 0.5 a lane,
so over 8 units always 3 or more lanes), which the bake notches into the land; the hand's kind and a ladder the words name still win
(ADR 0408); rooms too narrow for a ledge keep the ladder. On main's shipped world 77 ground ways climbed such a face by a ladder the
profile chose; 8551-8563 is one (27.5 units, a 19-unit face in one sample). New facts row way.ground_piece; check
tests/test_long_climb_ramp.py; the found tool's GroundWays.choose mirrors it (tests/zigzag_ledge_smoke.gd).
Not covered here, filed as FIX.1305: on main 42 of 46 shipped ledges are redrawn as ladders, "notch lost" (the planes stage writes the
land after the notch). Until that holds, 8551's new ledge may still be drawn as a ladder. The fins: the notch cuts the land under the
lanes; relief_land's fins are not kept off the cells separately.
Needs a bake. Capture rooms: 8551, 8563 (look from the south at the face).

## From FIX.1305, 2026-12-21

8551|8563 moves here from FIX.1305. It is still a 27.5-unit ladder chosen by 'profile', not by a lost notch: replaying ground_piece.choose() gives a ledge with wide=True and a ladder with wide=False, so ground_ends.wide_enough() (the rooms' width) decides it. The planner finds a whole course on that face. Next: a small branch on top of FIX.1305 part a in which, for a face taller than ladder_most(), the band the face holds decides, not the rooms' width. Acceptance: 8551 to 8563 is drawn as a ledge zigzag up the face.

## Independent review

Reviewer: a fresh reviewer, 2026-12-17. Judged SHA: 348d222f43. That is older than what landed: the landed commit 624ae509c1 was made on top of it. Verdict: LAND, with one nit: point at the switchback plan of FEAT.186 (steep level exits). Original: <storage>/ticket-analysis-1216/oldbugs-3-review.md.

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: 624ae509c1; check: test_long_climb_ramp (read) why: the named case is still there: shipped ways.json.gz has 8551 down = `ladder` (support face). Record 2026-12-21: ground_ends.wide_enough() (room width) still picks the ladder for this face; the planned follow-up is not on main. not checked: the other long faces; fins.

## Traced 2026-12-23 (Stabilize): not finished, back to open

8551 down stays a ladder on main and on bake2. ground_ends.wide_enough() refuses the ledge (half width, MAPEDIT.54: 0.73 under 0.75), and without that rule bake2's ledge planner (FIX.1305) still finds no course on this jagged 23-unit face, while main's older planner does; so the 'Next' step written above is not enough. Dropping the width rule for tall faces would give ledge courses to 111687|112026, 8216|8235 and 8538|8540 on bake2, not to 8551. What remains is what the user asked for on 2026-11-04 ('A rule for all long climbs, not this pair'): the land eased under long climbs, no fins on their cells. Large; plan it on the land of bake2 once that has landed. Nothing built.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 8563-play-south shows the climb between 8563 and 8551 still as a tall dark cliff with a narrow stair up its face, not a ramp or switchback over 3 cells; 8551-play-south shows the same dark cliff; 8551-down, 8563-up and 8563-close still show sharp angular rock fins on the ground round the climb.

Look at: room 8551, up side toward 8563 (the climb face), and room 8563 looking at the climb toward 8551

Pictures:
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8551-play-north.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8551-play-south.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8551-up.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8551-down.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8551-overview.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8551-close.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8563-play-north.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8563-play-south.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8563-up.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8563-down.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8563-overview.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.371/8563-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Nothing of the request is built: 8551 to 8563 is still a tall dark cliff of angular fins with a narrow stair up its face, not a ramp or switchback (8563-play-south, 8551-play-south).

## Note 2026-12-24

2026-12-24 refix, WIP on fix/371-refix-1224 @ 72d16959be, NOT landed, nothing run (no tests, gate, bake or pictures). Cause of the spiky face: the FEAT.74 step (bake/planes/massifs.py lay_step) lays the whole rise (~27 units) as one cut face on the face line that wanders up to 3.5 units. Change: a step taller than way_shape.ladder_most() uses face_line.SHARES[-1] (0.35); ladder_most() moved to bake/shared/way_shape.py, and the facts guard's allowed reader moved with it. New test in tests/test_updown_steps.py. Still not built (the request of 2026-11-04): land eased, ramp or switchback over 3 cells, face height capped; 8551 stays one tall ladder (room 0.73 under LEDGE_ROOM 0.75). That needs the floors of long climbs spread in the height solve: a larger job than this ticket's size. Wakes step 5 (planes) and what follows. Other makers that draw the same side at full wander may leave a mismatch at the face's ends and corners: check in a picture.

## Independent review 2026-12-25 · 1c4a0d0ef8 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 1c4a0d0ef8
- verdict: hold
- check: test_long_climb_ramp.py
- source: storage/verify-queue/review-repaired-1225.md
- holders: indemma-reviewer-1225
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Note 2027-01-01

The user, 1 Jan 2027, asked to choose between a path cut back and forth into the cliff with the rooms' floors unchanged (recommended) and a gentler ramp over three or more cells: "Do the recommended option". So: the switchback cut into the face, floors unchanged, for the next bake.

## Note 2027-01-01

1 Jan: built, fix/long-climbs-0101 @ 5597ce66dd, for the next bake (wakes step 5 and what reads it, 6w, 8s). 97 climbs taller than a ladder: paths in lanes 69 to 83, ladders 28 to 14 (11 of them ladders by their words). 8551 to 8563 gets seven lanes; floors and walks unchanged. The path is a rock shelf 0.75 in front of the face, not a notch in it. Review 417 running; Godot, bake and pictures owed.

## Note 2027-01-01

Review 417 (5597ce66dd): LAND for the next bake. A notch is not feasible: the land holds one height per point, and ADR 0523 took the old notch away. To look at after the bake: 7032|7045 and 8687|8699, lanes 1.8 apart, the body may brush rock. Smokes owed: ledge_points, zigzag_ledge, ledge_rock, path_climbs, ways_ends, found_fresh, found_equivalence. A test for STEP_SMOOTH_REACH is missing.
