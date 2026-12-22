---
id: "FIX.152"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.152"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.152 — rectangles_smoke red on main: 18 near/beside failures of 127k around 6942 and 13801
## Goal and scope

Split out of FIX.148 (2026-10-14, branch `opencode/fix-148`), which triaged the seven map-tier tests red on
main. Observed on main (765712b1), `--map=/home/db/mume/adra.xml`:

```
Rectangles smoke: 2000 rooms of 29991 compared (94 sized, 500 in spaces) in 1301 ms
Rectangles smoke: compared { "index": 30082, "rect_of": 1073, "beside": 4292, "across": 4292, "adjacent": 2260, "overlap": 2696, "near": 2114, "pick": 19484, "free": 9742, "skipped by a miniature": 858, "skipped by a room off whole cells": 160 }
Rectangles smoke: FAILED (18)
```

18 of 127,330 checks fail, in the near/beside family around the rooms 6942 and 13801: the rectangle
index's answer and the rect queries differ for those rooms. Give the case its verdict, as FIX.132 did for
pandora_areas_smoke: a regression in the index or the queries, or an expectation a deliberate landing
superseded, citing the commit that changed the result.

## Acceptance

- The smoke green on main, or each failing check updated to what the game counts today with the superseding
  commit cited; no assertion weakened without that cite.
- If the index and the queries genuinely disagree, the two agree again and a focused regression stays behind.

## Current triage

**The verdict (2026-10-14, branch `opencode/fix-152`, worktree `/home/db/mume/mume3d-fix152`): a superseded
expectation, not a code regression.** No layout, rule or index code changed by any of the landings below, and
the rectangle index is right in all 18 checks: what is stale is the smoke's other side, its reimplementation of
the pre-R1 cell lookups (`old_beside`, `old_near`, `old_pick`, `old_covered`, `old_cell_free`, read today
through `rooms_at()`), which assumes a room stands in the whole cells of `size_of()`. That holds for every room
on the grid; it does not hold for the rooms a **hand squeezed into a part of a cell**, and by 2026-10-09 the map
has them in the world frame. For those two questions the smoke compares are two questions, and the rectangles are
the game's (`docs/room-rectangles.md`, section 2: `beside`, `near`, `pick`, what is drawn, walked and picked by):

| the check | the index (rectangles) | the cell lookups | why the rectangles are right |
|---|---|---|---|
| `beside(13801, west)` | `["13800"]` | `["13800", "13903"]` | 13903 stands in the **west half** of 13800's cell [317, -196, 0] (A054), so it is two halves west of 13801, not beside it: 13800's east side is what 13801's west side touches |
| `beside(16085, east)` | `["16173"]` | `["16172"]` | 16173 was squashed into the **east half** of 16085's own cell (A061) and touches it; 16172 is a further whole cell east |
| `near(6942, 3)`, `near(13801, 1)`, `near(106267, 3)`, `near(7518, 1)`, `near(112250, 1)`, `near(117223, 1)` | the room is not named | 6961, 13903, 112361, 7515, 112485, 116937 are | `near()` is the rooms whose **rectangle** reaches the square about the centre; a room in the north half of a cell 3.25 cells away does not reach a square 3 cells about it, though its cell is in the ring |
| `pick_room((215.46, -41.76))` (116924's cell), `pick_room((572.70, -81.74))` (111339's), `pick_room((99.10, -63.21))` (113743's) | 116937, 112485, 113746 | 116924, 111339, 113743 | each point falls in the squashed room's rectangle; the cell lookup returned the first room of the cell without asking where the point is |
| `rect_of(16085)`, `16076 beside 16085 shares …`, `113743 beside 113741 shares …`, `113746 beside 113741 shares …` | the half it stands in | the whole cell of `size_of()` | a room 0.5 across shares half a side with what it touches, so `overlap() >= 1.0` and `rect_of() == Rect2(cell - 0.5, size)` — both written for whole cells — do not hold |

All 18 trace to the 22 rooms of the world frame that stand off whole cells and are held by no miniature
(`squashed_rooms()`, printed by every run): 10140, 10348, 104383, 106029, 106078, 112269, 112270, 116924,
116937, 13800, 13903, 16000, 16085, 16173, 6961, 6964, 7515, 7516, 7625, 7626, 7627, 78758. Each is a hand
entry with its reason and its undo in its evidence (`data/overlays/spaces.json`, origin hand, `arrow:<id>`).

**The bisect** (each row: the same smoke, `--map=/home/db/mume/adra.xml`, in its own worktree):

| commit | date | rectangles_smoke | what |
|---|---|---|---|
| `cef755eee` (parent of c1751321c) | 2026-10-09 15:36 | **0** failures, "Rectangles smoke: ok", 127,900 checks | green |
| `c1751321c` | 2026-10-09 15:43 | **3** failures: `near(7518, 1)` and two `pick_room` in (398, -62) | **the first red.** "The trail shift's layout: the Bruinen pocket one cell west" (MAPEDIT.16 item 6): the user's 2026-10-08 "at the river, there two river rooms need to be compressed and squashed" put 7515 and 7516 in the west and east halves of cell (398, -62) so the bend (7517) can stand a cell west |
| `835abf425` (parent of b782bda34) | 2026-10-10 23:16 | 3 (the same three) | — |
| `b782bda34` | 2026-10-11 00:22 (+0200) | **18** failures (15 new) | **the landing that turned it red.** "The arrows: 58 placements stored as hand data (S-2 / R.4 step 2)": tools/arrow_census.py's apply step wrote 58 placements — move 22, **squash 23**, slot miniature 8, instance 5 — on the user's 2026-10-10 "Ship the fix, skip the doubtful for now" and "This shouldn't be a dynamic rule, this is very much desired movement"; arrows 498 → 353, 23 new cuts. Its squashes put ten more pairs of world rooms in halves of one cell (A052, A054, A059, A060, A061, A063, A066, ...) |
| `87d99e9de` (main) | 2026-10-14 | 18 | as filed |

Off-cell rooms of the world frame are older than the red — 104383 since `55dadd41d` (2026-10-04, FIX.70's
Harlond gate), 7625/7626/7627 since `172edd05f` (2026-10-10, the ruined catacomb entrance) — and they broke
nothing while none of them, nor a neighbour, fell in the 2,000-room sample (seeded 1729). The two landings above
added enough that 18 did; the red is a *sampling* of a standing difference between the two views, not a
behaviour change in the index.

**What was done.** No assertion weakened and nothing about whole-cell rooms changed: the escape the smoke already
had for rooms off whole cells (`6340d186a`, 2026-10-01, added for the Pandora layer's cut rooms in Goblin-town,
which live in an instance's frame) now covers the world frame as well — it was scoped to
`frame_of(id) != WORLD`, which is what let the squashes through. Behind the escape, the rooms are held against the
geometry itself, so the exception is named rather than silent:

- `squashed_rooms()`: the world's rooms off whole cells, no miniature's, printed with their rectangle, cell and
  the room they share it with.
- `squashed_agree()`: for each of them and the cells round them, `pick_room()` must give the room whose
  rectangle holds the point (`rooms_holding()`, read through the cells round the point and the rectangles, not the
  cell's list) — the room that holds it alone when only one does, "" when none does; and `near()` must name every
  room whose rectangle reaches the square about its centre and no other.
- `squashed_pairs()`: the census's pairs held as the rectangles have them — 13903 beside 13800 and not beside
  13801, 16173 beside both 16085 and 16172, 116937 above 116924, 6961 above 6964, 7515 west of 7516,
  7625/7626/7627 in thirds, and the rest — each with the half named in its message.

The smoke is green on `/home/db/mume/adra.xml` again: **127,171 checks** (was 127,330 with 18 red), 194 skipped
by a room off whole cells (was 160: the escape now reaches the world frame), 1,005 `pick, off cells`, 44
`near, off cells` and 25 `beside, off cells` added.

## Validation

`./run.sh --headless --script tests/rectangles_smoke.gd -- --map=/home/db/mume/adra.xml`:

```
Rectangles smoke: 22 rooms of the world stand off whole cells, held by squashed_agree(): 10140 [P: (499.5, -28.5), S: (1.0, 0.5)] of (500, -28, 0) with 10348; ...
Rectangles smoke: 2000 rooms of 29991 compared (94 sized, 500 in spaces) in 1983 ms
Rectangles smoke: compared { "index": 30082, "rect_of": 1039, "beside": 4156, "across": 4156, "adjacent": 2155, "overlap": 2566, "near": 2050, "pick": 18866, "free": 9433, "skipped by a miniature": 858, "pick, off cells": 1005, "near, off cells": 44, "beside, off cells": 25, "skipped by a room off whole cells": 194 }
Rectangles smoke: ok
```

Worker gate at handoff: `tools/quick_gate.sh rectangles_smoke --map=/home/db/mume/adra.xml` — **PASSED in 83 s**
(scripts_compile_smoke, architecture_smoke, overlay_source_smoke, rectangles_smoke, 4 of 4, none cached; logs in
/tmp/mume3d-gate-343524). Only `tests/rectangles_smoke.gd` changed, so no map smoke covers anything new; the
gate's ALWAYS pair (architecture_smoke, overlay_source_smoke) covers the tree and the shipped layers' sources.
The new checks were given a negative test: one expectation flipped to a wrong room failed the run with
`beside(13800, west) is ["13903"], not ["13801"]`, then the good file was restored.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Branch: `opencode/fix-152`, worktree `/home/db/mume/mume3d-fix152`, on main's 87d99e9de.
Owned paths: `tests/rectangles_smoke.gd`, `docs/tasks/backlog/fixes/FIX.152.md`.
Implemented: the off-whole-cells escape extended from an instance's frame to the world frame; the squashed
rooms' rectangle answers held by `squashed_rooms()`, `squashed_agree()`, `rooms_holding()` and
`squashed_pairs()`; the bisect table; this record.
Validation: the smoke and the gate above, headless; nothing drawn on screen.
Next action: land (only the integrator pushes main).
Blockers / unverified: none. A later hand squash, or a layer that stands rooms off whole cells, moves which rooms
the escape takes out — by design, as `6340d186a`'s is; each prints itself in the run. The bisect ran in three
sibling worktrees (`/home/db/mume/mume3d-bisect152a` at `835abf425`, `-b` at `b782bda34`, `-c` at `cef755eee`),
removable once landed.

Proposed TODO / changelog text (the integrator's): **FIX.152: rectangles_smoke's 18 near/beside failures are a
superseded expectation, not a regression — the smoke's cell-lookup model assumes rooms on whole cells, and the
Bruinen pocket (c1751321c, the user's 2026-10-08) and the arrows' 23 squashes (b782bda34, the user's 2026-10-10)
put 22 rooms of the world into halves of a cell, where the index's rectangle answers are right and the cell
lookups cannot say. The off-whole-cells escape 6340d186a wrote for the Pandora layer now covers the world frame,
and the squashed rooms are held against the geometry: a point picks the room whose rectangle holds it and
`near()` names the rooms whose rectangle reaches the square.** rectangles_smoke is green on main again
(127,171 checks).
