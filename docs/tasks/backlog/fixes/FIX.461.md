---
id: "FIX.461"
kind: "fix"
status: "done"
priority: "P2"
area: "camera"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.461 — Trees and boulders (MultiMesh props) between the camera and the character are not faded
## Goal and scope

Split from FIX.80 (2026-11-12). The camera keeps its line to the body clear of the land and the rock that stands as land
(OrbitRig.kept()), and built things fade where they part the eye from the body; the MultiMesh props (trees, boulders,
the canopy's trunks) are neither counted nor faded, so a tree or a boulder between the camera and the character can hide
them. Readability over atmosphere: nothing may occlude the view of the character.

## Acceptance

- A MultiMesh prop standing in the line from the camera to the body does not hide the body, at every zoom.
- The keep-out does not count props (a forest would jerk the camera); no transparent pass for the props.
- Per-frame cost small on the ThinkPad (shader work, no per-instance CPU walk each frame).

## Decisions and evidence

Decided by Fable, 2026-11-12, user asleep (the FIX.80 decision): file separately; the way to do it is an opaque-pass
dither discard in the prop shaders inside a narrow cone round the line from the eye to the body (as the land's last-resort
cutaway does), not a count in the keep-out.

## Handoff / resume

Updated: 2026-11-12 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: find the prop shaders the MultiMesh trees and boulders draw with and add the cone discard
Blockers / unverified: none

## Validation

Named checks: a new test: camera_prop_fade_smoke.gd (to be written by the fix: a MultiMesh prop standing on the line from camera to body is faded at every zoom).

## Capture

Room: unknown, ask the ticket's owner (a room with trees or boulders between camera and character).
## Closed (2026-12-17)

Solved another way, the way the 2026-11-12 decision named (an opaque-pass dither discard in a narrow cone round the line from the eye
to the body), by FEAT.291's SightClear (done) and FIX.558 (done). On main 1a36bd05f7:
- src/runtime/world/shaders/palette.gdshaderinc sight_amount()/sight_cleared(): a fragment in the cone from the eye to a little short of
  the figure (`sight_line`, `sight_figure`, set by SightClear.send()) is left out, a 4x4 ordered pattern at its edge; opaque pass, no
  transparency. Called by palette_opaque.gdshaderinc (palette.gdshader, tuft.gdshader), palette_both, palette_cutout and
  palette_canopy: every palette-drawn opaque thing.
- The MultiMesh props are palette-drawn: kit trees through DressingLook.material_of() (Palette.shade()/foliage()/canopy()), the filler's
  and the side drawer's trees and crowns (map_filler.gd, side_draw.gd), room trees' bark (room_trees.gd), barrier rocks
  (barrier_batch.gd), cover clutter, the instance surround's rock, terrain dressing.
- The keep-out counts no props (OrbitRig.kept(): land and land rock only); cost is shader work only.
- Third person: on in full at every tilt and zoom (SightClear.radius_for(..., third=true), FIX.558). The room view (tilt 0.8 and up,
  looking down) leaves it off by FEAT.291's design; the leaves have their own wider cone at every tilt (SightCone, palette_canopy).
- Rule test: tests/landscape_view_rules_smoke.gd sight_rule().
That the leaves, the lids, models and the palette use more than one cone is FIX.808 (one sight rule), not this ticket.
