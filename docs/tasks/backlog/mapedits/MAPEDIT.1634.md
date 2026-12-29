---
id: "MAPEDIT.1634"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
topic_plan: "self"
fast_check: "test_specs_apply.py"
deep_check: "Compare the solved rooms, house frontages, east wall and tower ladder against the approved plan"
verification: {"visual": "Straight east wall, all 14 fronts, east crown matches west with climb from landing"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
landed: "71dad2c927dd 2026-12-29"
landed_work: "decab31a044c"
review: {"reviewer": "revieweast", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "04677a3146ab", "verdict": "land", "check": ["test_specs_apply.py", "test_fornost_small.py"], "measured": "Full-scale temple, glade and stair occupy 8 m plots. Straight wall, 14 full house fronts, no change to projected map marker geometry.", "remaining": "Inspect 116183, 108503 and tower views after combined bake", "source": "storage/fornost-city29/review-1634-2.md", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851", "landed": "71dad2c927dd 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1634 — Fornost straight east wall, Dreary Glade and matching high gate towers

## Request

The user: “I would squeeze, move do whatever to move this Dreary glade and its stair, but keep the square form for the walls. It seems possible.” “Also, Keep the towers at the gate same height. just make the eastern higher as well” “Ok, continue”. Follow readings/fornost-2026-12-29/placements.csv at knowledge 97a3bc9. Keep all 14 house fronts, no protrusion, both roofs at level 3, unchanged gate passage, landing, exterior and Minas. Verify layout, ring, vertical connection and spec replay.

## Visual checks

Capture rooms: 116183, 17856, 108503

## Acceptance

- Straighten the east wall on x 223.5. Keep the temple, Dreary Glade 116183 and spiral stair 116184 east of gardens 3893 inside it. Retain the 14 full house frontages, existing exits and unchanged arch to Minas.
- Raise east tower 17856 to level 3 with west tower 17860, retaining the climb from 17855 and the passage below.

## Validation

Capture rooms: 116183, 17856, 108503
Check the new wall and fronts and the landing to roof climb after the package bake. Compare the dry layout to the approved plan, replay the hand specifications and check all affected joins.

## Independent review 2026-12-29 · 04677a3146ab · revieweast

- reviewer: revieweast
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 04677a3146ab
- verdict: land
- check: test_specs_apply.py, test_fornost_small.py
- measured: Full-scale temple, glade and stair occupy 8 m plots. Straight wall, 14 full house fronts, no change to projected map marker geometry.
- remaining: Inspect 116183, 108503 and tower views after combined bake
- source: storage/fornost-city29/review-1634-2.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
