---
id: "FEAT.292"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FEAT.292 — Camera-relative WASD in the low third-person view

Type: grilling, then task
Area: input
Depends on: FEAT.291
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16: "We probably need to think more about wasd movements, as it will work also in this third person mode
with nice view." In the landscape view (FEAT.291) the camera may face any way, so W as "north" is confusing: W should
mean "away from the camera". Code facts: [code-facts.md](../../distance-dial/code-facts.md) (Movement keys).

Today: letters and keypad send absolute compass words (`navigator.move_key`). Only first person maps letters relative to
the facing (`CameraController.fps_direction` -> `FirstPersonView.relative()`, the 90-degree quadrant of the bearing); the
keypad stays absolute there.

In scope:
1. In the landscape view, W/A/S/D map relative to the orbit camera's yaw by the same quadrant rule as first person (one
   shared function for both, not a copy). The keypad stays absolute, as in first person.
2. Make the mapping visible: the player must always know which exit W means. Proposed: the exit markers or guides of
   the current room show the letter in this view, and they turn as the camera turns across a quadrant border.
3. A diagonal camera (yaw near 45 degrees) is the hard case: add a dead band or snap so that W does not flip between two
   exits on a small mouse move; state the rule.
4. Up and down (E/Q) stay as they are. Decide whether W/S become up/down when the only way ahead is a stair, as first
   person does (`FirstPersonView.vertical()`).
5. Keyboard turning of the orbit camera (there is none today): two keys to turn by 90 degrees, so the view can be driven
   without the mouse.

Out of scope: the Room view (top-down stays absolute), first person (unchanged), free movement inside a room.

## Acceptance

- In the landscape view, pressing W moves to the exit that lies most nearly away from the camera, for every yaw; A, S, D
  accordingly. In the Room view and on the keypad nothing changes.
- The letter shown on an exit is the letter that moves through it, always.
- Turning the camera slowly across a diagonal changes the mapping once, not back and forth (hysteresis).
- A setting turns relative keys off (absolute everywhere).

## Validation

- A table test of the mapping: yaw in steps of 5 degrees, each letter, expected compass word, including the hysteresis.
- A behaviour test: letters shown on the exits equal the mapping.
- A short live try by the user is the real acceptance (movement feel); say so at hand-over.
- `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- Grilling skipped: the user, 2026-11-16, after trying third person: "Seems to work. Without wasd switching as well does
  not feel proper yet." The coordinator's brief gave the defaults below; each is a **default chosen 2026-11-16, the user
  may change it**.
  - (a) In Third person W/A/S/D are relative to the camera by default; Settings > Interface > "Letters follow the camera"
    turns that off (absolute everywhere; map-loader.json `relative_keys`, a client setting like the key preset). The
    High view stays absolute even when turned by right-drag or by the turn keys (north stays W there: the high view is
    the map view). First person is unchanged. The keypad stays absolute in every view.
  - (b) Stairs: first person's `vertical()` rests on the crosshair or a steep pitch, which mean nothing for an orbit
    camera that always looks down at the figure; only its "the way ahead is a stair" part is kept: W (or S) goes up or
    down where its compass way is no exit of the room and the room's way up or down has its stairwell on that side of the
    figure (`ThirdPersonKeys.stair_for()`). A and D never.
  - (c) Keyboard turning: `view.turn_left` / `view.turn_right`, a quarter turn eased over 0.3 s, in the High view and
    Third person (nothing in first person). Keys: **comma and period** (the < and > keys: turn left, turn right), and the
    **Left and Right arrows**; no free letter is left, no game key used any of the four (Up/Down are the command line's
    history only while typing). The turn ends facing a compass way exactly, so the mapping after it is exact; dragging
    the camera during a turn stops it.
- One mapping: `RelativeKeys` (`src/runtime/world/relative_keys.gd`); first person (`FirstPersonView.relative()`,
  `facing_index()`, `CameraController.fps_direction()`) and third person (`ThirdPersonKeys.direction()`) both call it.
- Dead band: a held quadrant is kept until the bearing is more than **50 degrees** (45 + `RelativeKeys.HOLD_DEGREES` 5)
  from its middle: 5 degrees past each diagonal, a 10-degree band centred on it. Turning right the mapping changes at a
  bearing of 50, turning back it changes at 40 (the table in `tests/relative_keys_smoke.gd`).
- Letters: `ThirdPersonKeys.show()` stands one `SteadyLabel` per exit of the body's room (made by
  `RoomExits.marker_label()`, warm yellow, 22 px, drawn over everything) at the point the room keeps for that exit's
  marker (`RoomExits.EXIT_POINTS`, recorded by `build_exit_marker()` for every side and way, marker or not): low over
  the floor on a plain side, over the exit's own words where it has some, over the way up or down. Up and down show E/Q,
  and W or S too where a stair takes the letter. Rebuilt when the room, its view, the quadrant or the figure's place
  changes; gone in the other views and with the setting off.
- Not remapped: only `InputController.play_action()` with `compass` false (the letter keys and a Binding's `#do move.*`)
  maps; the keypad (`compass` true), typed commands, aliases, speedwalk and clicks send their compass words as they are.
- Pictures (off-screen, Forward+): `storage/wasd-view/raw-r1` beside the checkout (`--third-person`, new flag of
  `tools/world_capture.gd`: orbit views in that mode). 117098 at bearings 0, 45, 90, 200: each of the four exits carries
  its letter, readable, matching the mapping (45 held on north from the start). Room 1 (a walled court with a stair) at
  0/90/180/270: four letters and E at the stair. The stair rule taking W was not pictured; the behaviour test walks it.

## Handoff / resume

Updated: 2026-11-17 CET
Commit: feat/wasd-view (see the gate stage for the SHA)
Implemented: points 1-6 of the brief: RelativeKeys (shared), ThirdPersonKeys (mapping with hysteresis, stair rule,
letters at the exits, quarter turns), the two turn actions, the setting (Settings > Interface, map-loader.json).
Validation: tests/relative_keys_smoke.gd (fast, the yaw table, 179 checks), tests/third_person_keys_smoke.gd (map: the
letter shown at each exit walks through it at seven turns in five rooms found by rule; high view, keypad, setting off,
typed word unchanged; the quarter turn), first_person_smoke, ghost_look_smoke, key_map_smoke, input_routing_smoke,
view_modes_smoke passed. menu_smoke was red on main already (FEAT.291's renames and "Data collection program" not in its
tree); "Letters follow the camera" joins those missing lines; not changed here.
Next action: coordinator packages it (no bake: code and tests). The user tries the feel live: movement feel cannot be
judged from pictures.
Blockers / unverified: movement feel; the stair rule on a real stair in a picture.
