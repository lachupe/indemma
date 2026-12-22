---
id: "FIX.80"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.80"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1655-1682"
closed: "2026-11-27"
---

# FIX.80 High mountains between the camera and the character do not go see-through and block the view

## Current triage

**2026-11-12 (ThinkPad UI-10 worker): the open decision taken, the land half closed.** Decided by Fable, 2026-11-12,
user asleep: no fade of the land. The rule is "the camera keeps its line to the body clear" (OrbitRig.kept(): lift or
pull in, the land beside the line read since FIX.344); relief beside a clear line is fine and the land stays in the
opaque pass (a transparent land costs every frame on the ThinkPad and sorts badly); the land's cutaway stays the last
resort only (camera panned off the body, or the body under the land), since its wedges are worse than the relief they
open. The other half, trees and boulders (MultiMesh props) in the line, is filed as FIX.461 (an opaque dither discard in
a narrow cone round the line, not a count in the keep-out, so forests do not jerk the camera). Nothing in code changed
for FIX.80 itself; FIX.357 (same package) made the keep-out's reading cheaper. Pictures before/after at 15261 (bearing
315, zoomed out to 40) and 8223: storage-notes/ui-package-10-2026-11-12/ beside the checkout on the test machine.
**For the user (morning look):** at 15261 zoomed out, and anywhere in the mountains: is the body always in view? If the
relief beside the line still bothers, reopen with a picture.

**2026-10-15 (night-camera): nothing contained left to fix headless; what remains is the user's look and one
decision.** Read again in code on main (fe3c328c8):
- The line itself is held: OrbitRig.keep_out() (src/runtime/world/camera_rig.gd:271) lifts or draws in the camera so no point of
  the line from the eye to the body is under the drawn land or crosses the rock that stands as land (SightLand: cliff
  faces, a cave's RockCap, a footprint's ground); tests/camera_keep_out_smoke.gd (map tier) holds it in 15 rooms of
  the Redhorn Pass, the Grey Mountains climb and the Misty block. So "distant to the character, close to the camera,
  hides the body" no longer happens by the heights or the marked rock.
- The fade of built things is by the line, not by distance to the body: a wall fades where its plane parts the eye
  from the body (Chamber.update_wall_visibility(), src/runtime/rooms/chamber.gd:45), a miniature's rock cap, shell, icon and lids
  where their box meets the segment eye-body (LocalSpaceRoot.update_lids(), src/runtime/world/local_space_root.gd ~1410-1450).
  The report's "picks by distance to the character" is not what the code does any more.
- The land's last-resort cut (world_terrain.gdshader `cutaway`, CameraController.land_cut(),
  src/runtime/app/camera_controller.gd:81) is off while the camera keeps the line.
- What is NOT see-through, by design so far: the land's relief BESIDE a clear line (it can fill part of the screen),
  and MultiMesh props (boulders, trees), which the keep-out does not count. The land's shader has no see-through
  path; making it fade would put the whole land in the transparent pass (0f44b67f2's body: not built).

**For the user (decision):** after looking at the keep-out at 15261 (The Redhorn Pass, the default view, bearing 315,
zoomed out to 40): is a fade of the land beside the line still wanted, or is the view acceptable as it is? Status kept
`open` until that word.

Evidence: ["TODO.md:1655 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1655–1682

- **FIX.80 High mountains between the camera and the character do not go see-through and block the view** (F H · U H ·
  I M · C M) *the user, 2026-10-05, screenshot from above The Redhorn Pass (#15261, mume 2491160, 380,-152)*: "high
  mountains which are distant to the character, but close to the camera do not go transparent and block the view". A
  tall rock face and slope stand between the camera and the body and fill the right half of the screen, solid, while
  the walls and props close to the character fade as the occlusion rules make them. The fade seems to pick by distance
  to the character, so land far from the body but near the camera is never faded. Wanted: whatever stands between the
  camera and the character and hides them goes see-through (or the camera is kept in front of it, MAPEDIT.12), the
  land's relief included, by the line from the camera to the body rather than by distance to the body; never darker,
  readability over atmosphere. Owner: Map soil and occlusion issue (with MAPEDIT.12, the camera inside the mountain).
  **The half that keeps the camera in front, landed 2026-10-08 (2eda9fe2, mended by 3ccd6f69), unseen** (MAPEDIT.12's
  keep-out, tests/camera_keep_out_smoke.gd in the map tier): the line from the eye to the body is clear of the drawn land in every pose
  measured, so the land no longer hides the character. Still open, for the user's look and whoever holds
  src/runtime/world/map_window.gd: relief beside that line can still fill part of the screen and is never see-through (the
  land's shader has no see-through path; fade_walls() fades walls and lids only), and mesh-only rock (RockMass, cliff
  pieces) is not counted. Decide after seeing the keep-out whether a fade of the land is still wanted.
  **The land's cut along the line of sight, 2026-10-08 (branch camera), its firing look unseen:** the world land's
  shader (world_terrain.gdshader, `cutaway`) took the land within 20 + 0.3 a unit of the line that stood over it less
  2, three of its four limits planes: with the camera keeping the line itself it only took land BESIDE a clear line
  and opened straight-edged wedges onto the background (7972: 852 square units, none within 1.5 of the line; 7630
  after the catch-up bake). Now the last resort: off while the camera keeps the line to the body (OrbitRig.keeps(),
  CameraController.land_cut()), on (eased) when it is panned or drawn off the body or the body is under the land;
  the body's own width (4 + 0.06 a unit); no plane (three soft limits, two moved by the land's noise, a noise
  threshold, a tinted rim). **Left:** no picture shows the new cut opening the land (no view found where it does); a
  cut over a body under the land can still show the background through its core (nothing is drawn under the land).
  **2026-10-08 (branch camera):** mesh-only rock is counted now (MAPEDIT.12's note: at 15261 the default view showed
  only rock, which was the cave's RockCap in the line, not relief beside it); the fade of the land beside the line is
  still the open half, for the user's look.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: none for this record (read in code on fe3c328c8; branch night/camera touches only a comment in
src/runtime/app/camera_controller.gd for FIX.92)
Implemented: nothing; findings above.
Validation: none new (tests/camera_keep_out_smoke.gd holds the line, map tier).
Next action: the user's look at 15261 and the answer to the question above.
Blockers / unverified: the user's decision whether the land beside a clear line should fade.
Proposed TODO / changelog text: none (no change).

## Done in part (2026-11-02, FIX.344)

The keep-out now reads the land to either side of the line as well (OrbitRig.beside(), KEEP_SIDE 1.0), so a
corner or a thin wall that the line clips between two points lifts or pulls in the camera (8223 Mountain Peak).
Still not built, as above: the land has no see-through path (a fade would put the whole land in the transparent
pass), so the design choice stays pull-in over fade.
