---
id: "FIX.2318"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
topic_plan: "self"
fast_check: "test_way_heights.py"
deep_check: "Check open and blocked columns and the supporting terrace slab on level 3"
verification: {"visual": "Climb the aligned ladder from the east landing to a supported roof with a clear hole"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
landed: "b4ce6c83dc81 2026-12-29"
landed_work: "decab31a044c"
review: {"reviewer": "revieweast", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "04677a3146ab", "verdict": "land", "check": ["test_way_placement.py", "test_way_heights.py", "test_buildings_over.py"], "measured": "Aligned clear 9.2 m ladder above 17855 and protected wall-top slab, three-storey and blocked cases kept out.", "remaining": "Run upper_storey_town_smoke and inspect 17855 and 17856 after combined bake", "source": "storage/fornost-city29/review-1634-2.md", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851", "landed": "b4ce6c83dc81 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2318 — Support a two-storey ladder and masonry below a linked tower roof
## Goal and scope

The user, 2026-12-29, “Also, Keep the towers at the gate same height. just make the eastern higher as well” and “Ok, continue”. MAPEDIT.1634 moves 17856 to level 3 above 17855 at level 1. Support that unobstructed climb and the wall top slab in the general vertical way and terrace rules. The recorded layout governs the rise.

## Acceptance

- Join a clear pair in a two-level column, keeping a 9.2 m reach at both ends despite float rounding and the opening through the masonry.
- Keep an occupied intermediate level out of that rule and leave ordinary one-storey links and unrelated roofs alone.

## Validation

Capture rooms: 17855, 17856
tests/test_way_placement.py, tests/test_way_heights.py, tests/test_way_columns.py and upper_storey_town_smoke after the combined bake. Check the rooftop and ladder hole from both directions.

## Independent review 2026-12-29 · 04677a3146ab · revieweast

- reviewer: revieweast
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 04677a3146ab
- verdict: land
- check: test_way_placement.py, test_way_heights.py, test_buildings_over.py
- measured: Aligned clear 9.2 m ladder above 17855 and protected wall-top slab, three-storey and blocked cases kept out.
- remaining: Run upper_storey_town_smoke and inspect 17855 and 17856 after combined bake
- source: storage/fornost-city29/review-1634-2.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
