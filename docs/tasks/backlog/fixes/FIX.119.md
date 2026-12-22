---
id: "FIX.119"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.119"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1519-1532"
closed: "2026-11-02"
---

# FIX.119 Columns the words set out drawn as one piece at a random place

## Current triage

Rows arranged, but stacked pillar geometry and missing kit pillars remain; original random-column symptom partially superseded.

Evidence: ["TODO.md:1519 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1519–1532

- **FIX.119 Columns the words set out drawn as one piece at a random place** *the user, 2026-10-08*: "Another remark.
  Very often descriptions mention "columns at the walls" and in the room there is like exactly one column randomly
  somewhere".
  *Done on the branch `columns` 2026-10-08/09:* arranged columns stand as the words set them out; measurements and rules in docs/history/todo-done-2026-10.md
  *Still wrong or open:* a tall pillar is the 4.2 file stretched in height, so under the Bronze Hall's 11.6 its foot
  block is a tall box (a shaft to stack is wanted: **a pillar in three pieces, foot, shaft, head, for each kit**); the
  elven, mannish, orcish and timber kits have no pillar and their rooms draw the generic dark column; the count does
  not grow with a room larger than a cell; a reading's count (`n`) reaches the rule only where its words say the
  number; the columns of an arrangement cannot be dragged one by one in the editor.
  *The same fault in kin, counted and not fixed* (rooms whose words set several along or on the walls, and how many
  pieces they draw today): torches, sconces or lamps 109 (none 5, one 30, two 74); shelves or bookcases 109 (one 91,
  two 13); tapestries, banners or hangings 36 (one 34); benches 24 (one each); alcoves or niches 18 (none drawn: no
  such kind); tables 16 (one 11, two 5); statues 12 (one 9, two 3); arches 9 (none 6). The same reader would serve
  them by a `words` pattern a kind; benches, tapestries and sconces along the walled sides are the cheap ones.

## Handoff / resume

### 2026-10-15 night-props (branch night/props)

What was still open, checked against main:
- **Pillars in three parts for every kit: already done** (2026-10-09, "Pillars in three parts for every kit"):
  WallKitRule has `pillar_parts` for the dwarven (and ruined/defiled), orcish (and hewn), mannish, elven (and house)
  kits and the timber look; `MapProps.own_pillar()` / `stand_parts()` / `reach_ceiling()` stand foot, repeated shaft
  and head, not a stretched file. Only `cut_rock`/`dwarven_cut` (hewn rock with no culture) keep the kind's column.
- **A reading's count reaching the rule: already done** (409a46b2d: `n` and `where` of a reading reach arrange()).
- **The count did not grow with a room larger than a cell: fixed tonight.** Cause: `PropArrangement.spots()`
  (src/runtime/rooms/prop_arrangement.gd) laid places out for a room of one cell in the room's own ±8 frame, and a room
  drawn over several cells is stretched over them (LocalSpaceRoot.unstretch_by(), contents at their own shape), so
  Cargo Road (34358, Moria, 2x2) stood 6 columns 10.4 apart and 2.6 off two walls. Now `spots()` takes the room's
  `stretch` (MapLayout.dims_of(), each axis at least 1), works the places out at the room's size (as far apart and off
  the walls as in a cell; more along longer walls and rows, `stepped()`; corners in the corners; quarter points and
  rows spread), at most MOST taken evenly over the room, and gives them back in the room's frame. Rooms of a cell or
  smaller are unchanged (checked for every arrangement). `MapProps.arrange()` passes the dims.
- **Dragging the columns of an arrangement one by one in the editor: not done**, it needs an editor gesture the user
  has not agreed (no invented controls). Question for the user: should a column of a set be draggable alone (it then
  becomes a hand-placed column and leaves the set), or does the set move as one?

Rooms that change (arranged columns in rooms larger than a cell, shipped layers): Cargo Road 34358 (10 columns along
its west and south walls, 1.3 off them, 5.2 apart; was 6), A Great Hall 34277 (1x1.5: two rows of 4, 5.4 apart; was
rows of 3 stretched to 8.1), Warehouse 34359 (2x1: the four at quarter points spread with the room). Props golden
unaffected (it records what rooms hold, not where build() stands them).

Validation: new `tests/arrangement_size_smoke.gd` (mapless: every arrangement unchanged at a cell and below; 2x2
walls 12 = MOST on all four walls, 1.3 off, >= 5.2 apart; 1x1.5 rows 8 at 5.4; corners in the corners; with `--map=`
Cargo Road built at 2x2: 10 columns within 2.0 of a wall, 5.2 apart): pass, 32 checks.

Look at (user): Cargo Road 34358, A Great Hall 34277, Warehouse 34359 (Moria).

Proposed changelog: FIX.119 Columns the words set along the walls or in rows of a room larger than a cell stand
along its whole walls, as far apart as in a room of a cell, instead of a cell's set stretched (Cargo Road, Moria).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
