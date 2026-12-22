---
id: "FIX.104"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.104"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1361-1374"
closed: "2026-11-02"
---

# FIX.104 A wall's foot drawn out to lower ground: 618 sides in the towns, 557 of them reaching for a land their frame does not have

## Current triage

Wall stretch corrected, but repeated windows/frieze below floor and non-town cases remain unverified.

Evidence: ["TODO.md:1361 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1361–1374

- **FIX.104 A wall's foot drawn out to lower ground: 618 sides in the towns, 557 of them reaching for a land their
  frame does not have** *met on FIX.103 (A Cozy Bedroom 17532, Temple Ruins 2147: pieces at 2.0 to 2.2 times their
  height); fixed 2026-10-08 (branch walls)*. MapRoomView.reach_to_ground() takes a wall's foot down to the lower ground
  it straddles by drawing the piece out, its top kept. Counted as built over the 37 towns (tests/wall_stretch.gd):
  618 sides with a piece past 1.5 times its height, 602 of them rooms of a miniature inside an instance's frame
  (Fornost, the Grey Havens' patch, Tharbad...), up to 25 times (a quarter of 113504: walls 105 units deep). Cause
  there: SoilSkirt.context() read the world's land for every miniature's room, also one whose frame is an instance,
  where the world's heights at the frame's cell numbers are some other place's (the same fault as the chasm's slabs);
  the foot went down to it under the instance's ground, and what showed over the ground was the top of a piece drawn
  out many times. Land is read in the world's frame only now: 16 sides left, all in the world. For those, past
  RoomSides.FACE_STRETCH_MOST the piece keeps its height and stands on courses of itself down to the ground, each
  near its own height; 0 left but doorway arches, which reach down whole (2101 north, 1.8 times). Held in
  town_sides_smoke. Pictures: captures-2026-10-08/walls/FIX104-*. Unverified: the courses repeat a kit wall's windows
  or frieze under the floor line where the kit's piece has them; outside the towns nothing was counted.

## Handoff / resume

### 2026-10-15, night run (night-ground, branch `night/ground`)

Found: the courses did repeat a kit piece's windows, as the record's "unverified" feared. A survey of every town's
windows (`tests/wall_foot_courses_smoke.gd --survey`) found 248 courses under walls' feet, 78 of them a whole piece
again: `wall_detail` windows (11581 west, 1387 north, 1361 west, 11669, 11602, 108320, 14411...) and the dwarven kit's
whole wall with its plinth and cornice (97311 north and south, 50 north; Dum Khazdul). Two causes:
`MapRoomView.reach_to_ground()` gave `stack_courses()` no plain mesh, so a window piece was copied whole; and a plain
family wall stacked as courses was later swapped for a kit's whole piece by the dressing
(`RoomMaterials.dress_in_kit()`, `dress_piece()`).

Fixed: `reach_to_ground()` draws the courses with `RoomSides.course_of()` (as `raise_walls()` does) and marks them
`MapRoomView.FOOT_COURSE`; `MapRoomView.refit_course()`, called after either dressing swap, cuts such a course to the
new piece's plain course at the course's height, its top kept. Test: `tests/wall_foot_courses_smoke.gd` (map tier,
four rooms 97311, 11581, 1387, 17532): before 17 of 45 courses repeated a piece, after 0. Commit 462b1905a.

Status needs-verification: what is drawn changes. Look at the walls' feet under the floor line at Dum Khazdul
(97311 north and south, 50 north), High above the City (11581 west) and Master Bedroom (1387 north, the Road to
Grey Havens): plain courses, no window or band repeated. Still not counted: outside the towns.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
