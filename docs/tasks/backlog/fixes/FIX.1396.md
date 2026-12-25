---
id: "FIX.1396"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At ruin 1020 and at every room whose asked model does not stand, roof and walls stand together or neither does, and the room is lit as what stands"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Made-up rooms: a refused model line gives kit walls under the kit roof and keeps_inside false, a standing model behaves as today"
deep_check: "Replay over the baked rooms with a house_model line: every reader answers from the standing model, the rooms listed with what stands there"
implementers: ["91013d92-6920-40ba-89b2-c14c56704d00", "House kit"]
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1396 — A house whose model is refused still counts as that model for some readers: a roof hangs over the ruin 1020 with no walls
## Goal and scope

Request, the user's words:

- MAPEDIT.1419, 2026-12-09, 1021 Plains, of the ruin 1020 to its north:
  > no exit north. its fully sealed. Who intalled who model
- MAPEDIT.1420, 2026-12-09, 985 Plains, of the same ruin to its west:
  > also no exit west

Outcome:

A building whose asked model does not stand is a house of its kit for every reader: roof, walls, light and view. No reader takes the raw `house_model` line.

Area: house kit / layout. Priority: a roof hangs in the air at a place the user reported, and up to 55 rooms share the condition.

### Symptom

Pictures of 2026-12-21 (`<storage>/mapedit-batch/1221/plains-ruin/`, main f8f05de054, bake of rt030): the ways north and west are open now, but over Old Ruins 1020 hangs a whole flat stone roof with no wall under it, in all six views from outside.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: 1020's `look` still names `Ruined_Stone_Cottage.glb`, while its standing model is empty. ba8abb325c (2026-12-09) refuses a model with no doorway on an exit's side and builds the house of its kit.
- Proven in the data: 1020's north side has a closed wall record of the kit `dwarven_ruined`. The bake asks for a wall there, and the picture shows none.
- Read: `chosen()` at `bake/layout_py/map_buildings.py:48` returns the raw line, not the model that stands. So `keeps_inside()` and `housed()` still answer as if the cottage stood. `src/runtime/render/map_lighting.gd:340` then lights the room as open.
- Not proven: that this is what keeps the walls away. Which drawer leaves them out was not traced.
- 55 of the 227 rooms with a `house_model` line have an empty standing model in `rooms.json.gz`. Some may be empty for another reason, so 55 is an upper bound. Among them are 707, 118095, 118096, 9211, 18534 and 110721, which have open tickets.

## Acceptance

- Made-up case: a room named a ruin whose model line is refused has kit walls under its kit roof, and `keeps_inside` is false.
- Made-up case: the same room with a standing model behaves as today.
- 1020 without its hand sky row shows walls under its roof, or neither.
- The 55 rooms are listed with what stands there: a model, kit walls, or a roof alone. No roof stands alone.

## Validation

A rule test on the made-up cases above; the rooms on pictures after the bake.
Capture lines:

```
ruin-north:1021:side:north
ruin-west:985:side:west
```

## Decisions and evidence

- Map edits: MAPEDIT.1419, MAPEDIT.1420.
- The map-edit package of 2026-12-21 sets 1020 open to the sky by its words ("filled with rubble from the roof and the walls"). That hides this fault at 1020 only.
- FIX.1360 (707's cabin fades whole) reads the same flag, and 707 is among the 55: look at both together. FIX.1194 (a lid sits on its walls). MAPEDIT.1408 is the ticket of ba8abb325c.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (found on the pictures for MAPEDIT.1419 and 1420)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: which drawer leaves the walls out

## Note 2026-12-21

Lead, 2026-12-21: branch fix/house-issues-1221 @ c86c1e32e0 lays no lid where no walls stand. 24 open-world houses would then show nothing, so it lands only together with whole kit houses for them (goal 4, a plan with a doorway on every exit side), in one package.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
