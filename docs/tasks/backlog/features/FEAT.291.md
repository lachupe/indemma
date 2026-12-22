---
id: "FEAT.291"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FEAT.291 — Low third-person outdoor view: the landscape camera as a selectable mode

Type: task
Area: camera
Depends on: none
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16, on test pictures of the orbit camera tilted to about 13-20 degrees: "I am 100 percent positive, at
least this angle view made the image so refreshing. This needs to be added to the game, possibly even as default or main
mode." Spec: [distance-dial/spec.md](../../distance-dial/spec.md); pictures and how to retake them:
[poc/README.md](../../distance-dial/poc/README.md); code facts: [code-facts.md](../../distance-dial/code-facts.md) (Camera).

Give the outdoor orbit camera a second named view beside "Room view": the **landscape view**, low and looking across the
land with the horizon in the frame, the figure readable in the lower middle. No new camera class: the orbit rig already
tilts from 0.25 to 1.35 rad by right-drag; what is missing is a name, a key, a memory, and good behaviour at low tilt.

In scope:
1. Three view modes, one value (scope changed by the user, 2026-11-16: "redefine command behind current V key as toggle
   view mode rotation ... over fps, third person and high view"): **high view** (today's steep orbit, "Room view" until
   now), **third person** (the landscape view of this ticket: pitch about 0.25-0.30 rad, size about 30-46, yaw kept, not
   snapped north) and **first person**. V goes to the next mode, Shift+V to the one before; a direct action and a View
   menu entry for each. The mode replaces the first-person bool in the settings file and the profile (old files with
   `first_person: true` load as first person). Escape resets the orbit mode shown, as made.
2. Lower the player's pitch limit from 0.25 to about 0.14 rad outdoors (the "shoulder" pictures were taken at 0.16).
3. Persist the chosen view, pitch and size per profile (today nothing of the orbit camera is saved).
4. What stands between camera and figure at low tilt: near trees, bushes and room dressing (`Terrain_*` batches) between
   eye and figure fade or dissolve, by one rule in the spirit of `Chamber.fades()` (walls) and the land cut. Today trees
   have no line-of-sight fade at all. One mechanism for all palette-drawn scenery, not a list of cases.
5. The rig's keep-out (`keep_out`/`kept`): today it lifts the pitch when land is in the way. At low tilt this must not
   throw the camera back up to the old steep view on every hillock: prefer the land cut and moving in over lifting, and
   return to the chosen tilt when the land allows. State the rule you choose in the ticket.
6. Travel zoom and the combat camera keep working on top of the landscape view (they are overlays on size and look point).
7. Exits must still read: at low tilt the far side's exit label and floor marks are edge-on. Check the four sides of the
   test rooms; if an exit does not read, raise its label or show the guide (`RoomExits.build_guide`) in this view.

Out of scope: camera-relative keys (FEAT.292), indoors and instances (FEAT.293: keep today's behaviour there for now, i.e.
entering a roofed room or an instance falls back to the Room view tilt and returns on leaving), any change of scenery size
(FEAT.294 on). Whether the landscape view becomes the default is the user's call after trying it; ship it selectable.

## Acceptance

- One V press outdoors goes to the next mode; three presses return to the start; Shift+V goes the other way. The mode,
  and each orbit mode's tilt and zoom, survive a restart; an old settings file or profile with `first_person: true` starts
  in first person.
- At Old East Road Meets Greenway (117098) the landscape view shows the sky, the far mountains, the Bree miniature and
  the figure, as in `img/bree-junction-low-13deg.jpg`.
- Rule: in the landscape view, nothing drawn by room dressing covers the figure: for any room and yaw, a tree or bush on
  the line from eye to figure is faded. (A rule test on generated rooms, not a list of rooms.)
- Walking over rolling land (Combe, 118097, and the Grey Mountains foothills, 7649) does not make the tilt jump more than
  a few degrees per step, and it settles back to the chosen tilt.
- Entering a house, a cave or an instance in third person and leaving again returns to third person.
- First person and the overview still work from and to third person.
- Compatibility renderer: the fade works or degrades to hiding the piece; it never leaves the figure covered.

## Validation

- A behaviour test for the cycle, the direct actions, persistence and migration, and the fallback indoors (headless, no
  pictures).
- The rule test above for occluders (pure geometry: eye, figure, instance poses).
- Pictures, off-screen, Light job: the views of poc/README.md at 117098, 118097, 7649, 7646, each at yaw 0/90/180/270
  for the landscape view, plus a walk of ten steps through 118097 as a short sequence (one frame per step) to see the tilt
  hold. Compare with `img/`. Look at every picture: figure visible, horizon in frame, each exit of the room readable.
- `tools/quick_gate.sh`, then `tools/handover_check.sh`. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- The landscape look needs no scale change: `img/bree-junction-today-40deg.jpg` against `img/bree-junction-low-13deg.jpg`.
- Known problem to solve here: `img/combe-low-near-blocked.jpg` (a near tree and a hill fill the frame).
- In the mountains near slopes hide the horizon at 13 degrees (`img/grey-mountains-low-13deg.jpg`); the closer, lower
  "shoulder" view is the one that works there (`img/grey-mountains-shoulder.jpg`). Consider letting the landscape view
  close in when land is in the way, instead of lifting.
- Traps: the pitch clamp sits in `_unhandled_input`; `focus_room` sets size 21 and snaps north; `fps_map_angle` already
  remembers yaw, pitch and size across a first-person round trip (reuse, do not duplicate); wall fade (`Chamber.fades`)
  and lid fade (`looms()`, `CLOSE_ZOOM 60`) were tuned for a steep camera, so look at walls and lids of houses beside the
  road in the pictures; band trees on a closed side already hide with their wall (`fade_hides`).
- Decided while building (2026-11-16):
  - **Names and order.** Three modes, one value (`MapExplorer.view_mode`; `first_person()` is read from it): **High view**
    (the steep orbit; the menu's "Room view" is renamed, one name), **Third person** (this ticket's landscape view),
    **First person**. V: high -> third -> first -> high; Shift+V the other way. Direct actions `high_view`,
    `third_person`, `first_person`, unbound by default (no good free letter; the View menu has all three, ticked while
    shown; the minimap's View has High view and Third person); a Binding (`#do third_person`) puts one on a key.
  - **Presets.** High view: tilt 0.8 rad, zoom 21, faces north (as before). Third person: tilt 0.27 rad (15.5 deg), zoom
    36, keeps the camera's turn. One preset, not two: the "shoulder" view comes by itself where land is in the way (the
    keep-out moves in, below). Each orbit mode keeps the tilt and zoom the player leaves it at; Escape puts the one shown
    back as made. Player's tilt floor 0.14 outdoors (`OrbitRig.PITCH_LEAST`), 0.25 under a roof or in an instance.
  - **Keep-out at low tilt** (`OrbitRig.keep_steepest_for()`): the land may lift the camera only `KEEP_LOW_LIFT` (0.12 rad,
    about 7 deg) over a tilt under 0.4; for the rest it moves in in front of the first land in the line (the old move-in,
    `KEEP_NEAREST`); from 0.65 up the old lift to 1.35 holds, smoothly between. Release is the old slow one, so it settles
    back to the chosen tilt. What still stands in the line is the land cut's. Replaced 2026-11-18 by FEAT.309 job A
    (`ThirdPersonCamera`): the land lifts the low camera first, up to 1.35, and moves it in only past that.
  - **Occluders** (`SightClear`, palette shaders' `sight_cleared()`): any palette-drawn fragment (room dressing, trees,
    crowns, tufts, walls, props) inside the cone from the drawn eye to the figure's middle, short of the figure by its
    own body, is discarded (screen-door at the edge); on in full under 0.55 rad of tilt, off from 0.8 (the high view) and in
    first person. Discard, not alpha: same in the opaque pass and in Compatibility.
  - **Indoors / instances** (the simpler of the two choices offered): the cycle is unchanged; under a roof or in an instance
    third person stands at the high view's tilt and zoom and is itself again outside (`CameraController.keep_view()`).
  - **Persistence.** `view_mode` ("high" | "third" | "first") in map-loader.json and the profile's prefs, plus the
    profile's `camera` (each orbit mode's tilt and zoom). The old `first_person` key is read once (`CameraController.mode_in()`:
    true -> first person) and dropped when the mode is next saved; nothing writes it any more.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: feat/landscape-view a0c5bc926 (code); this note on top
Implemented: the three view modes (V / Shift+V round, direct actions `high_view`, `third_person`, `first_person` unbound,
View menu entries), `view_mode` replacing the first-person bool in map-loader.json and the profile (old `first_person`
migrated), per-mode tilt and zoom kept in the profile (`camera`), Escape resets the orbit mode shown as made, player tilt
floor 0.14 outdoors, the low-tilt keep-out (lift capped, move in), the sight clearing of palette-drawn scenery
(`SightClear`, every opaque palette shader), third person at the high view's tilt indoors and in instances.
Validation: quick_gate PASSED (11 of 11, python 58/58) at a0c5bc926; handover_check ok. Tests: landscape_view_rules_smoke
(fast: occluder rule, keep-out rule, walk over rolling land), view_modes_smoke (map: cycle, direct actions, migration,
persistence, indoor/instance fallback). Pictures (off-screen, Forward+ and Compatibility):
`storage/landscape-view/raw-r1`, `raw-r2`, `raw-r2c` beside the checkout. Bree junction (117098) matches
`img/bree-junction-low-13deg.jpg`; the mountains (7646, 7649) close in to a shoulder view where slopes stand in the line;
the walk through Combe holds the horizon steady frame to frame; the sight clearing cuts a hole to the figure through a
covering crown, the same in Compatibility.
Next action: coordinator packages it (no bake: code, shaders, tests only).
Blockers / unverified: (1) Combe is a miniature: world_capture sets the orbit size without the room's scale, so the Combe
pictures stand three times too far out and the figure is a speck; in game put_view() scales the zoom. Retake Combe at size
about 12 to judge it as played. (2) Exit labels: no exit of the test rooms lost its label or marks in the pictures, but no
exit of the four places has a marker label to test against; `build_guide` was not needed. (3) Walk frames 118096 and
118095 are drawn dark (their rooms' light), outside this ticket.
