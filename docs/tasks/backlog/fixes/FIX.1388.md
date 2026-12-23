---
id: "FIX.1388"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Wooden supports draw timber, stone pillars stay columns"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
landed: "76766a4e4085 2026-12-22"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_props_bake.py", "test_props_sky_layer.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "76766a4e4085 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1388 — Wooden supports are drawn as columns
## Goal and scope

Request, the user's words:

- MAPEDIT.1199, 2026-11-25, 101110 A Hidden Tunnel:
  > The desc states, this is a smoothly carved tunnel in a sandy (?) soil. So, i'd like sandy colours. and i guess if its well craften we should get some much more regular room sizes and smoothness? Pillars, for example are hidden in the soil atm. Also the pillars are of the wrong design i guess?

Outcome:

A support or pillar of wood under rock or earth draws `timber_supports`, clear of the wall.

Area: props. Priority: 27 rooms, by the worker's count.

### Symptom

101110 bakes `column` from "a few wooden support pillars". 27 rooms do the same from words with wooden, timber or beam. 101110 itself is set by hand in the map-edit package of 2026-12-21.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: 101110.
- Proven by running the props decision over every room (2026-12-22): the reading decides these, not a word rule. The reread
  had no timber kind, so it called wooden posts `column`, and `y13_look()` in `bake/props/looks.py` never asked the material.
  Three registry rows (`timber_support`, `timber_shoring`, `wooden_pillars`) said "the sides system draws it", which is not so.
- Read: pillars inside the wall come from `MapProps.arrange()` in `src/runtime/rooms/map_props.gd`. It set columns at fixed
  places of the cell and never asked the cave field how wide the hollow is; every other prop does (`PropSlots.usable()`).

## Acceptance

- Made-up case: "wooden support pillars" in a tunnel draw timber. "Stone pillars" stay columns.
- 101110 (hand row dropped), 115542 and 118621 show timber.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
tunnel:101110:orbit:200:0.7:26
supports:115542:eyes:0
supports-2:118621:eyes:0
```

## Decisions and evidence

- Map edits: MAPEDIT.1199
- FEAT.145 (word rules for props).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Handoff 2026-12-22

Built on fix/1388-timber-supports-1222 @ b75059e56e, not landed, not baked. 28 rooms change: 25 from column to timber_supports (5115, 17518, 38248, 95210, 95212, 95250, 95287, 95355, 98814, 101109, 101110, 105771, 112624, 115418, 115542, 118620, 118621, 118622, 121131, 123146 to 123151), 3 get a frame they lacked (1573, 105068, 115905). One frame stands for two posts, so eight timbers are four frames. Buried columns, stone ones too, are drawn back towards the room's middle or left out. Unchanged: wooden columns in buildings (113047, 117706, 118493) and masts (95615, 95624), which need a model of their own; rooms whose reread says none, lumber, beam or post (545, 6858, 96823, 112182, 112196, 115415, 14181, 14186, 118320, 118327). Not run: any Godot, so the seating and the reach to the ceiling are unproved. Next: tests/prop_amounts_smoke.gd and tests/props_smoke.gd, the bake, then pictures of 101110, 115542, 118621 and 95210.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_props_bake.py, test_props_sky_layer.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
