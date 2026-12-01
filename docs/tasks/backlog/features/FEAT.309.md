---
id: "FEAT.309"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.309 — Third person: settings for the walking camera and the key letters

Type: task (read first; numbers by the user's hand)
Area: world/camera, settings
Depends on: FEAT.291, FEAT.292 (on main)
Related: FEAT.307 (mouse look: its settings go in the same group)

## Goal and scope

The user, 2026-11-17: "camera zooming out, walking camera, is too agressive for the third person. This needs some settings
available. Some controlability in general, in gameplay settings or so." And, asked the same day whether the WASD letters'
display is configurable (it is not: one switch for the whole behaviour, a fixed size and colour).

1. **The walking camera in third person.** While walking the camera pulls out (the travel zoom: `TravelZoom`,
   `CameraController.pace_zoom()`); made for the high view, it is too strong in third person. In third person: a calmer
   default (how far it pulls out, how fast it does so and how fast it comes back), found with the user, and a setting:
   **Walking camera: off / gentle / normal** (off = the camera keeps the zoom the player set). The high view keeps its
   behaviour unless the same setting is wanted there (ask).
2. **A group of third-person settings** in one place (Settings > Gameplay or Interface, wherever "Letters follow the camera"
   is; one group named for the view), holding what exists and what is added:
   - Letters follow the camera (exists);
   - Show the letters at the exits (new: the behaviour without the letters);
   - Letter size: small / normal / large (new; today 22 pixels, noted as small);
   - Always show the letters, also when they equal the compass (new);
   - Walking camera: off / gentle / normal (new, point 1);
   - the default tilt and distance third person opens with (new: "remember my last" or the built-in);
   - mouse look, sensitivity, invert tilt (FEAT.307 adds them here).
3. Where they are saved: today `relative_keys` is in the client's settings (map-loader.json), not per profile. Decide once
   for the group (proposed: client-wide, as a matter of the player's hand, not of the character).

Out of scope: the camera's limits and the sight clearing (FEAT.291), the fight camera.

## Acceptance

- Every setting of the group changes what it says at once, without a restart, and is kept over a restart.
- Rule: with Walking camera off, the camera's size does not change while walking in third person.
- Rule: with the letters hidden the keys still follow the camera when that setting is on.
- The defaults are the ones the user chose after trying.

## Validation

Rule tests on the settings (each reaches its consumer; off means no change of size while walking). The feel is the user's
to judge in the game. `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- Open, the user's: the default for the walking camera in third person (proposed: gentle); whether the high view gets the
  same setting; client-wide or per profile.

## Handoff / resume

Updated: 2026-11-18
Commit: feat/third-person-camera (job A: the camera against land and objects)
Implemented (job A, the user's choice 2026-11-18 for a cliff behind: "stop + rise"):
- `ThirdPersonCamera` (src/runtime/world/third_person_camera.gd) holds the low camera's numbers. Land behind lifts the
  camera first, up to `OrbitRig.KEEP_STEEPEST` at the distance the player set; only past that does it come in, after the
  lift (`OrbitRig.keep_calm()`), never nearer than `ThirdPersonCamera.nearest()` (half the distance, 6 at least). The
  old low-tilt rule that capped the lift at 0.12 and moved in instead (`keep_steepest_for`, `KEEP_LOW_LIFT`) is deleted.
- The wheel stops at the wall (`OrbitRig.wheel()`): held in by the land, a notch out does nothing; a notch out goes no
  further than the land lets the eye go; a notch in starts from where the eye stands (`drop_held()`).
- Thin things (trees, bushes, posts, walls, a side's rock pieces) fade (SightClear) and never move the low camera.
- Point 1's walking camera: main's weaker third-person pace (`CameraController.third_walk_most()`) stands as landed;
  the WIP's off/gentle/normal setting was dropped from this branch.
Validation: tests/third_person_camera_smoke.gd, tests/landscape_view_rules_smoke.gd; quick_gate on the head.
Point 1's setting (branch feat/walk-camera-309, 2026-11-18): Settings > Interface > "Walking camera in third person":
Off (the camera keeps the player's zoom), Gentle (half of Normal's way out), Normal (main's pace, the default until the
user picks one). `CameraController.walk_camera`, `third_walk_most(base, walking)`; saved client-wide in map-loader.json as
"walking_camera" beside "relative_keys". The high view keeps its pace whatever is chosen. Validation:
tests/travel_zoom_smoke.gd (off keeps the zoom, gentle under normal, the file's word read).
Left (job B and after): mouse look (FEAT.307); the rest of the third-person settings group (point 2); point 3 is
settled as client-wide for this row only.
Blockers / unverified: the feel is the user's to judge in the game (a cliff at 118008, a forest).
