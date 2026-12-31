---
id: "FIX.2430"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
requests: ["4ec21f2c6626dc7de7e18504ebe58936"]
verification: {"scenario": "From 103155 the southern room's dome is off like the other roofs"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "ea87550717", "verdict": "land", "check": ["one_house_cutaway_smoke"], "source": "<storage>/topics/bugfixing-1230/review-337.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "mume-bc"]
stage: "handed-over"
branch: "fix/bugs-client-b-1231"
worktree: "mume3d-bf-2426"
stage_note: "Handed over in fix/bugs-client-b-1231 @ b5a4bc435e, no bake; gate passed 10 of 10; review 337 LAND"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2426", "branch": "fix/bugs-client-b-1231", "started": "2026-12-31T05:25:44Z"}
---

# FIX.2430 — Last Bridge Fortress: from the Guardroom the southern room keeps its domed roof while the rest is cut away
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> why is the southern room dome or ceiling not OFF. it is ONE place

Room 103155 (The Guardroom), request 4ec21f2c6626dc7de7e18504ebe58936, picture `<keep>/finds/request-pictures/4ec21f2c6626dc7de7e18504ebe58936.webp`, camera `{"fov_degrees": 40, "heading_degrees": 0, "looking_down_degrees": 45.8, "position": [4849.25, 56.02, 587.34]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- Standing in any room of the fortress on this floor, the southern room's roof and dome are off as the others are.
- The rule holds for every place: one place, one cutaway; count the places with a roof left on.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture shows the whole fortress without roofs, but the southernmost room (at the end of the short passage south) still wears a flat roof with a dome.
- The user's rule: the fortress is one place (`space:the-last-bridge-fortress`), so its roofs go off together. MAPEDIT.1642 also works on this fortress.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Independent review 2026-12-31 · ea87550717 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: ea87550717
- verdict: land
- check: one_house_cutaway_smoke
- source: <storage>/topics/bugfixing-1230/review-337.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

31 Dec: pictures p30-repeat*.jpg and p30-main-ours.jpg in storage/topics/bugfixing-1230: the southern dome is off with the other roofs. The larger bare ground patch beside the fortress is main's own (main 1f7e3df2f8 without this change shows the same ground, difference 0.0).
