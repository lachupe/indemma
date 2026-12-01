---
id: "LEGACY-the-landings-of-2026-10-07-08"
kind: "feature"
status: "done"
priority: "P2"
area: "Decisions waiting for the user"
legacy_id: "LEGACY-the-landings-of-2026-10-07-08"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6755-6798"
---

# The landings of 2026-10-07/08

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6755–6798

- **The landings of 2026-10-07/08** (archive: handovers/handover-2026-10-08/desktop.md (git tag docs-archive-2026-10-21), "Waiting for the user"; nobody has seen
  any of it drawn):
  - *The looks:* the chasm of Unqalome (`mgoto 60190`, then down) [FEAT.16]; the redone mountain path (`mgoto
    mume:2903819`) [B.6]; the hobbit homes outside the Shire (117659 in Bree, 118124 in Archet) [A.15]; the temple
    east of the Last Bridge (5705, 5706), the climb 7649 - 7645, the Warm Cave at 7630 [MAPEDIT.16]; the way pieces
    at the orc mine (`mgoto mume:586765`) and the catacombs (`mgoto mume:5928717`) [FEAT.12]; the camera on the
    Redhorn (15259, 15261) and zoomed out in a town [MAPEDIT.12, FIX.80]; the deathtrap's post [FEAT.11].
  - *The map-editing block's seven questions* (archive: tasks/mapedit-block-2026-10-07/TASK.md (git tag docs-archive-2026-10-21), at its end, in full)
    [MAPEDIT.16]. Five on the Bruinen move (item 6): (1) which rooms are the block: every room of columns 400 to 406
    from row -62 north to -57 plus everything west of 7531 north of the river, or only the trail and river rooms
    named; (2) its north edge: do 7730, 7731, the woods 7732 / 7733 and the branch 7604 - 7606 move with it; (3)
    7516 and 7515 both in one cell, half a cell each; (4) is "the river to the east" the tributary 119470 / 7693 /
    7694, so that 7625 - 7627 stand in row -58 and the way north to 7628 is a made road three or four cells long;
    (5) now on the old land, or after a bake. And: (6) item 1's "Outside 2 entrances should be the same type":
    which two, and which type (today: the castle model at the temple, a cave's mouth at 5706, a small hut at
    103154's iron door and at the gate 5567); (7) item 2: one big dark tower for all four places drawn as a dark
    tower, or only for the two with a 3 x 3 footprint.
  - *Done unasked in the block, to confirm or undo:* 103154's iron-door hut moved into the cell 5704 left
    [MAPEDIT.16]; and whether the door-only rock caps that are huts, a cottage, a mill or a tree by name get a sky
    or a hand entry each [FIX.89].
  - *The way kit:* keep the cleft for a full storey, use it for half a storey, or drop it (a figure squeezes
    through; the adviser would drop it); redo the throne (a hole in its seat) and the scree slope, or take community
    models [FEAT.12].
  - *Meshy:* the bigger dark tower is made (21 of the 150 credits): look at the Barracks from 7727 and say whether
    the dark keep stays, and whether its 40 units of height are right [MAPEDIT.16 item 2]. The dwarven open archway
    was not generated, since `dwarven/gate` is already an open archway carved on both faces; **when should a dwarven
    way hang no leaf?** Options: (a) as now, every door a stone leaf that swings with the door's state; (b) a way
    with a nameless door hangs none and stands as the open archway; (c) only the ways MUME gives no door at all take
    the kit's archway instead of the dungeon kit's dark arch, which is MAPEDIT.15's proposed fix [A.15, MAPEDIT.15].
  - *Tests:* `reach_preload_smoke`'s threshold of 90 %: take the last 3-4 ms a room off the soil skirt, or lower it
    [T.18]; a nightly full run on the desktop, yes or no [T.17b].
  - *The camera and the click:* should a click read the land as drawn now rather than as of the last walk [FIX.92];
    after seeing the keep-out, is a fade of the land beside the line still wanted [FIX.80].
  - *The machine:* MMapper (../MMapper, db/frontend-protocol-impl) is one upstream commit behind (6a0ae0ec, a
    weather particle assertion), not merged: the user's call [archive: handovers/handover-2026-10-08/desktop.md (git tag docs-archive-2026-10-21)]. (The tidy-up is done, on the user's word of
    2026-10-08: origin holds main, `frame-cost` and `tree-lite` only, every retired branch has an `archive/` tag,
    .git/claims is empty and .claude/worktrees is 4 GB.)

Answering these unblocks the items in brackets. Decided on 2026-09-30 and 2026-10-01, and so no longer here: the
modes from GMCP only, plain "Climb", the transcript and command line hidden offline, hit on F1 and flee on keypad
0, the accounts read from the old recordings, the footprint blend, FIX.20's low mark on steep sides, Mobile on
integrated GPUs, the travel zoom, the trapdoor (only the door state moves it), and D1 to D5 of the architecture
plan.

## Wrap-up 2026-10-25

The user, 2026-10-25: "Are all topics from the cleanup closed? Wrap up, i guess and close". Every item of this bundle was checked against the records and the code on main; each is mapped below to a standalone record (its status in brackets), to work already done, or to an obsolete line. The bundle is closed; the work lives on in the records.

| Item | Result |
| --- | --- |
| Look: the chasm of Unqalome (`mgoto 60190`) [FEAT.16] | done on main: FEAT.16 (done) |
| Look: the redone mountain path (`mgoto mume:2903819`) [B.6] | record B.6 (needs-review) |
| Look: the hobbit homes outside the Shire (117659, 118124) [A.15] | record A.15 (needs-review) |
| Look: the temple east of the Last Bridge, the climb 7649 - 7645, the Warm Cave 7630 [MAPEDIT.16] | record MAPEDIT.16 (needs-verification) |
| Look: the way pieces at the orc mine and the catacombs [FEAT.12] | record FEAT.12 (blocked) |
| Look: the camera on the Redhorn and zoomed out in a town [MAPEDIT.12, FIX.80] | record MAPEDIT.12 (needs-verification), FIX.80 (open) |
| Look: the deathtrap's post [FEAT.11] | record FEAT.11 (needs-verification) |
| Map-editing block questions 1-5 (the Bruinen move) | done on main: MAPEDIT.16 item 6 records "the plan is settled (the user, 2026-10-08)" with the answers in the archived BRUINEN-SHIFT.md; record MAPEDIT.16 (needs-verification) |
| Question 6 (which two "Outside 2 entrances" and which type) and 7 (one big dark tower or only the two 3 x 3) | record MAPEDIT.16 (needs-verification); question 7 is answered there (the user, 2026-10-08: the two large ones, on adra.xml only the Barracks) |
| Done unasked in the block, to confirm or undo (103154's hut; door-only rock caps) | record MAPEDIT.16 (needs-verification), FIX.89 (needs-verification) |
| The way kit: the cleft, the throne and the scree slope | record FEAT.12 (blocked) (its text: the cleft is drawn nowhere on today's map) |
| Meshy: the bigger dark tower from the Barracks; the dwarven no-leaf rule | record MAPEDIT.16 (needs-verification), FEAT.97 (open) |
| Tests: `reach_preload_smoke`'s threshold of 90 % [T.18] | done on main: T.18 records the user's 2026-10-08 decision, the test holds 70 % |
| Tests: a nightly full run on the desktop [T.17b] | record T.17b (needs-review) |
| The camera and the click [FIX.92]; the fade of the land beside the keep-out line [FIX.80] | record FIX.92 (needs-verification), FIX.80 (open) |
| The machine: MMapper one upstream commit behind (6a0ae0ec) | obsolete: an MMapper-side merge dated 2026-10-08, the user's call in that repository; no mume3d record |
