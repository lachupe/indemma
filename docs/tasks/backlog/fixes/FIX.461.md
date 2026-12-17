---
id: "FIX.461"
kind: "fix"
status: "open"
priority: "P2"
area: "camera"
renamed_from: []
owner: "unassigned"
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
