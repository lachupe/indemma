---
id: "FIX.2427"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
requests: ["de48da871a7bbaba548a05805d9c27a8"]
verification: {"scenario": "In 5770 the found door east reads as a door of its wall"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/doors-1230-new"
worktree: "mume3d-bf-2368"
stage_note: "With the door tickets of 30 Dec, one worker"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2368", "branch": "fix/doors-1230-new", "started": "2026-12-30T21:02:19Z"}
---

# FIX.2427 — Path to the Inn: the hidden door east is drawn as a stone wall panel in a timber frame
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> why is this door out of stone

Room 5770 (Path to the Inn), request de48da871a7bbaba548a05805d9c27a8, picture `<keep>/finds/request-pictures/de48da871a7bbaba548a05805d9c27a8.webp`, camera `{"fov_degrees": 40, "heading_degrees": 60.3, "looking_down_degrees": 33.5, "position": [4693.29, 11.14, 791.83]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- The found east door of 5770 reads as a door that fits its timber-framed wall, not as a slab of masonry.
- The rule holds for every found hidden door in a timber-framed wall, not for this room alone.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture shows large panels of stone blocks between brown timber posts on the east side, with nothing that reads as a door. The console shows `open exit east` and `close exit east` typed just before.
- Map seed: 5770 east to 5773 is a door with the flag HIDDEN, no name of its own but `door`. A hidden door may be made to look like its wall on purpose; here the leaf was already found and opened, so the question is which look a found hidden door in a timber house wears.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Note 2026-12-30

Still so on main (2026-12-30), not cured. Cause: the old_stone* wall kits in data/props/wall_kits.json say leaf: stone though the kit's own leaf is timber; bake/edges/door_look.py:425-430 gives a hidden door the material stone and way_sides.py:374 makes it a plain slab. 19 hidden ways of the kind. Decision (Bugfixing session, from the user's words 'why is this door out of stone'): once found, the door wears the kit's own timber leaf; before it is found nothing changes. Only hidden doors change, not the kits' other doors. Bake edge/door look: goes with a later bake, never a bake of its own.
