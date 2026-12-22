---
id: "FEAT.307"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FEAT.307 — Third person: the mouse turns the camera without a button held

Type: task (a short read of the input routing first)
Area: world/camera, input
Depends on: FEAT.291 (landscape view), FEAT.292 (letters follow the camera); both on main
Related: FEAT.293 (third person indoors)

## Goal and scope

The user, 2026-11-17: "Additions to third person mode. It really feels like the mouse should move the camera. not only via
right click."

Today the orbit camera (`OrbitRig`, `src/runtime/world/camera_rig.gd`) turns only while the right button is held. In third
person the mouse should turn it freely, as in a third-person game, while the HUD, the log and the tooltips stay usable.

Proposed behaviour (to confirm on the first build, by the user's hand, not by pictures):
1. **Mouse look in third person.** In the third-person view mode the pointer is hidden and held, and moving the mouse turns
   the camera (yaw) and tilts it (pitch, inside the limits FEAT.291 set, the land's keep-out (`ThirdPersonCamera`: rise, then in)
   still holding). The wheel zooms as today. First person and the high view are unchanged in this ticket.
2. **Getting the pointer back.** The pointer returns, and the camera stops following the mouse:
   - while a key is held (proposed: Alt), for a quick click on the HUD;
   - by a toggle (proposed: a key and a direct command, as V has `view` commands), for longer work with the HUD;
   - by itself whenever something that needs it opens: the game menu, a dialog, a container or shop window, the editor,
     the map overview; and when the window loses focus.
   When that thing closes, mouse look comes back.
3. **Clicks while looking.** With the pointer held, a left click acts on what is under the middle of the screen (the thing
   the camera looks at): the same pick a click does today, with a small mark in the middle so it can be aimed. The right
   button keeps a use (proposed: none in this mode at first).
4. **Typing is untouched.** Keys go to the command line as today; mouse look takes no key away from it.
5. **Setting.** "Mouse turns the camera in third person" (on by default once the user has tried it; until then off, with the
   toggle), and a sensitivity value, both in the same place as "Letters follow the camera" (FEAT.292). An invert-tilt option.
6. FEAT.292's letters follow the camera, so walking with WASD while turning with the mouse must feel right: the 50 degree
   hysteresis there may need a different value when the camera turns continuously. Check by walking a road with turns.

Out of scope: gamepad; first-person mouse look (it has its own way today); the indoor cutaway (FEAT.293).

## Acceptance

- In third person, moving the mouse with no button held turns and tilts the camera; the tilt never leaves FEAT.291's limits.
- Every HUD element can be reached within one key press or hold, and anything that opens a window frees the pointer by itself.
- Leaving third person (V, or a view command) always frees the pointer; the pointer is never left hidden after the game
  window loses focus, a menu opens or the mode changes (rule test over the input routing: no state holds the pointer with a
  window open).
- The setting off gives exactly today's behaviour.

## Validation

Rule tests on the routing (who holds the pointer in which state; a fed mouse motion turns the rig only in the right states).
The feel cannot be judged from stills: the user tries it in the game; SCREEN is `ask`, so nothing opens on the user's screen
without asking. `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- Open, the user's to choose after a first try: the key that frees the pointer (Alt held proposed), whether mouse look is the
  default in third person, what the right button does.

## Handoff / resume

Updated: 2026-11-18
Commit: feat/mouse-look-307
The user, 2026-11-18, on how the pointer comes back: "We already have something for FPS, escape or so. Use exactly the
same." First person frees and takes back the pointer with Escape only (Alt is the ghost's step), so third person does the
same.
Implemented:
- One state for the pointer held for looking, `MouseLook` (src/runtime/world/mouse_look.gd), shared by first person
  (FirstPersonView) and third person (OrbitRig); FirstPersonView's own `looking` and `set_looking()` are gone, every caller
  asks `ports.body.look`. So whatever frees the pointer (the large map, the character sheet, the inventory, the profile and
  start screens) frees it in either view.
- Settings > Interface > "Mouse turns the camera in third person" (`CameraController.third_mouse_look`, saved client-wide
  as "third_mouse_look"; on as shipped since 2026-12-05, see Slice "default on"). Ticked, third person holds the pointer, a mouse move with no button turns and
  tilts as a right drag does (inside the rig's tilt limits, the land's keep-out unchanged), the crosshair shows and a
  left click acts on the middle of the screen (CommandRunner.mouse(), as first person), Space + click escapes towards the
  room in the middle. Escape frees it and takes it back (InputController.escape(), after the large map, as in first
  person); the high view never holds it; unticking frees it at once.
Validation: tests/mouse_look_smoke.gd (fast), tests/first_person_smoke.gd third_person_mouse() (map tier: the verifier's);
quick_gate on the head.
Left / the user's to say after a try: whether it becomes the default; a held key that frees the pointer for a quick click
(the user mentioned "holding alt or ctrl or something", but first person has none today: Alt is the ghost's step, Ctrl a
command modifier; not built); sensitivity and invert tilt (point 5: the right drag's numbers for now); point 6 (the letters'
50 degree hysteresis while the camera turns continuously) unmeasured: walk a road with turns.
Blockers / unverified: the feel is the user's to judge in the game.

### Slice: default on (2026-12-05)

The user, 2026-12-05, after trying v0.0.1: "TPS default should be follow the mouse". Point 5's plan ("on by default once
the user has tried it") is now done: `CameraController.third_mouse_look` and a settings file that names nothing both
mean on. A settings file that already saved `"third_mouse_look": false` (every install that opened Settings) keeps it;
the launcher's fresh-start reset gives the new default. first_person_smoke checks the shipped value.
Branch feat/tps-mouse-default.
