---
id: "FIX.940"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "19f714aea21d 2026-12-05"
stage: "shots"
branch: "fix/main-reds-1205"
stage_note: "landed 2026-12-05, test-only: python3 tools/verify_tickets.py prove FIX.940 (no pictures)"
prove_by: "body_scale_smoke,door_words_smoke,first_person_smoke,presentation_smoke,rectangles_smoke,vertical_entrance_smoke,view_modes_smoke,way_object_smoke"
---

# FIX.940 — Main reds 2026-12-05: view_modes, presentation and rectangles smokes held to the rules again
## Goal and scope

Three Godot smokes red on main (6382f829c) held to today's rules again; the coordinator's batch "fix main tests" (the user:
"May be fix main tests?", 2026-12-05). Test files only: tests/view_modes_smoke.gd, tests/presentation_smoke.gd,
tests/rectangles_smoke.gd. The two other reds of that batch are FIX.941 (body_scale_smoke) and FIX.942
(vertical_entrance_smoke).

Fact and owner: none new; the checks follow FEAT.307 (CameraController.third_mouse_look), FIX.794 (WayObject the one side
drawer) and FIX.915 (MapCatalogue.room_of_key()).

## Acceptance

- view_modes_smoke, presentation_smoke and rectangles_smoke pass on the stored map.

## Validation

`tests/run_all.sh --jobs=1 --map=... view_modes_smoke presentation_smoke rectangles_smoke`; tools/quick_gate.sh.

## Decisions and evidence

Notes: `<storage>/main-reds-1205/NOTES.md`.
- view_modes_smoke: FEAT.307 (6524538fe) ships "Mouse turns the camera in third person" ticked (the user, 2026-12-05: "TPS
  default should be follow the mouse"); with it ticked Escape frees the pointer (InputController.escape()) instead of
  resetting the view. The test unticks it before its Escape-reset section; the ticked Escape is first_person_smoke's.
- presentation_smoke: no code makes a `DoorFrame` node since FIX.794 slice 2c (729d101cf); a secret door is the surround's
  own door once found, never a built frame (the user, 2026-11-08), held by door_words_smoke and way_object_smoke. The two
  DoorFrame checks are removed.
- rectangles_smoke: since FIX.915 the shipped layers key unserved rooms `mm:<map id>`; the test loaded the shipped stack
  under its made-up map, whose rooms 3, 4, 12, 13 then took the Blue Mountains' hand lines (`mm:3`...). The test loads its
  own file alone; the class itself is FIX.941.

## Handoff / resume

Updated: 2026-12-05
Commit: branch fix/main-reds-1205
Implemented: the three test changes above.
Validation: see the hand-over line.
Next action: land.
Blockers / unverified: none
