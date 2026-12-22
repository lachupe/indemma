---
id: "FIX.92"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.92"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1540-1552"
closed: "2026-11-02"
---

# FIX.92 A click reads the land of the last walk; two picks near a miniature's footprint land in the wrong room

## Current triage

Geometry picking near miniature rectangles and cached-walk land semantics unresolved; minimal fixed-camera repro first.

**2026-10-15 (night-camera): (a) fixed; (b) does not reproduce, now held at the steepest angle too.**
- (a) Cause: RoomMenu.ground_hit() (src/runtime/app/room_menu.gd:119) read Walker.ground_field(), whose land is `Walker.land`,
  kept only when a walk reads it (Walker.land_height()): null until the first walk (over the land between the rooms the
  click then met no land and fell back on the cell heights, LayoutLand.ray_floor()), and stale once the land was
  drawn anew (the room mask moves with the body). Fix: the click reads the land as drawn now through a field of its
  own, Walker.drawn_field() (src/runtime/app/walker.gd, after ground_field(); land_now() once a frame), so the land a walk
  under way and the figures' ground stand on is left alone (the contract 3ccd6f69 set for the camera). Taken as the
  obvious reading of "the click reads what is drawn"; if the user wanted the click to read the last walk's land
  instead, that is one line back.
- (b) With the click on the land as drawn, local_spaces_smoke's picks at 117063, 1191, 117078 and 117651 agree at
  the game's angle (zoom 48 and 400): the two picks of 3ccd6f69's body (0.6 off patch:mume:14342778's footprint;
  103346 on house:mume:1758033's) no longer occur (the camera that moved the test's points was mended in 3ccd6f69).
  A third pose was added, zoom 400 at the steepest angle the player can set (pitch 1.35): there one point at 1191
  (screen 448,1173) disagreed only with the test's own expectation, which took the first room listed in the cell; the
  game picked 110531 (Sheepfold), the room whose rectangle holds the point, where two rooms share the cell (110493
  Animal Trail). The test now expects what RectIndex.pick_room() does: of the cell's rooms, one whose rectangle holds
  the point (the eye's room, then the drawn ground's room, then the first). No change to the pick by rectangle.

Evidence: ["TODO.md:1540 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1540–1552

- **FIX.92 A click reads the land of the last walk; two picks near a miniature's footprint land in the wrong room**
  (F M · U L · I M · C S) *left open by the fix of the camera keep-out's faults, 2026-10-08 (3ccd6f69's body;
  CHANGELOG); leads, not chased*. (The number 91 was a ticket filed and taken out the same night, bd9f6e76, and
  CHANGELOG names it; it is not used again.)
  (a) A click reads the land as of the last walk, not as drawn now: `Walker.land` is what a walk under way stands on
  and what the click reads (`Walker.ground_field()`, `RoomMenu.ground_hit()`), and it is kept only when the walker
  reads it (`Walker.land_height()`). That is the documented contract; whether a click should read the land as drawn
  each frame is the user's call (U).
  (b) With the land as drawn each frame, a point 0.6 outside a miniature's footprint rectangle still picks a room of
  it (`RectIndex.pick_in_spaces()` asks by cell; patch:mume:14342778 seen from 117063), and at the camera's steepest
  angle a point on house:mume:1758033's footprint picked 103346 at 1191. Both showed only because the keep-out had
  moved local_spaces_smoke's points; neither is from the night's landings. To do: reproduce each with a fixed camera
  in a test, then decide whether the pick asks by rectangle.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: branch night/camera
Implemented: Walker.drawn_field(); RoomMenu.ground_hit() reads it.
Validation: tests/local_spaces_smoke.gd --map=adra.xml green, 8366 checks
(/home/db/mume/storage/night-2026-10-15/camera/local_spaces_c.log); tests/camera_keep_out_smoke.gd has a new check
(a click onto the land with the walker's land taken away meets the land where the drawn one does), red before the fix
by construction (no land: ground_hit() returned {} there).
Next action: the user clicks on bare land near rooms before walking (e.g. right after loading, around Bree's gate
117063 zoomed out) and in the Grey Havens at 1191 at the steepest angle: the menu names the room under the pointer.
Blockers / unverified: no live click was made; nothing was looked at on screen.
Proposed TODO / changelog text: "FIX.92: a click reads the land as it is drawn, not as the last walk read it (before
the first walk it read no land at all); picks held at the steepest camera angle too."

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
