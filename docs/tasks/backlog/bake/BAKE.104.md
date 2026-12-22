---
id: "BAKE.104"
kind: "bake"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["PERF.199"]
owner: "unassigned"
verification: {"measurement": "Seconds of 8f and 8g before and after"}
topic_plan: "self"
fast_check: "tests.test_far_levels, tests.test_cover_field, tests.test_way_shapes, tests.test_godot_reach, tests.test_fact_owners"
deep_check: "rehearsal bake, next normal bake"
---

# BAKE.104 — Eight small faults around the far view and the room tiles, among them a read of 16 seconds done twice
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Code spaghetti and rewrites, bugs - what do we have to fix?" and "Is the calculation efficient?"
Found on 2026-12-22 while the far view (step `8f`) moved onto all cores (PERF.174), outside that job. None of them stops a bake.

1. `8f` reads the layout and the land once more to make the three small land pictures that `8i` has just made: 15.8 s (`bake/far/far_levels.py`, class `Pieces`, `land_inputs.from_pieces()`). It should take `8i`'s pictures. Rule 1.4.
2. `room_tiles.bin` holds the sums of the scripts that made it (`bake/room_tiles/export.py`, `stamps`), so the file is new after a changed script although no room changed. The game reads only the entry `dial`. Rule 2.5.
3. `8g` reaches 67 scripts and 23 tables; what it draws needs a few of them. A change of any other draws the pictures again. The same cure as for `8f`: move what it draws with into a small group of scripts. Rule 4.2.
4. `8f`'s Godot run has a limit of 7,080 s for a job of 16 s: a hung driver would hold a slot for two hours (`far_levels.py`, `limit`).
5. `7c` is charged 1,000 MB for each worker and uses 55, so it gets fewer workers than it could have when memory is short.
6. `bake/surface/cover_field.py` keeps the window it works on in a module variable (`SOLVING`) that a run fills and clears.
7. The registry (`docs/contracts/facts.json`, `land.far_texels`) names a record `far_levels.drawn_by` that nobody writes any more; the store still holds 679 old pieces of it (BAKE.139 removes such kinds).
8. `tests/test_way_shapes.py`, `test_every_godot_step_that_draws_a_way_holds_the_table_in_its_data`, passes when no step draws a way at all: it goes over a list that may be empty.

Fact and owner: none changes.

## Acceptance

- Each of the eight points is gone, or has its own ticket with the reason why it does not belong here.
- The far tiles, the room tiles and the near ground field keep their bytes; `room_tiles.bin` changes once, by point 2.

## Validation

Fast: `tests.test_far_levels`, `tests.test_cover_field`, `tests.test_way_shapes`, `tests.test_godot_reach`, `tests.test_fact_owners`. Deeper: the rehearsal bake (`tools/rehearsal.py`), then the next normal bake.

## Decisions and evidence

- The report on PERF.174 (`<storage>/bake-review-1221/checks/perf174/out/`), read again by the Bake session on 2026-12-22.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker of the Bake session after BAKE.102; points 2 and 3 fit to BAKE.149 and BAKE.170
Blockers / unverified: none
