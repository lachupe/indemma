---
id: "BAKE.207"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "the laptop's Loading spends at most 2 s in the wall facts, every room equal to ShellFacts.of"}
topic_plan: "docs/plan/bake-track.md"
fast_check: "tests/fill_facts_wait_smoke.gd, tests/test_bake_recipe.py"
deep_check: "parity over the whole map; next bake; one laptop start"
---

# BAKE.207 — The bake writes every room's wall facts, the game reads them at Loading instead of working out 30,000 rooms
## Goal and scope

Request: the user in chat to Performance, 2026-12-25: "Yes, align with bake session. It like had a plan for this. You part would be more to check if we really load the information in efficient way." and 2026-12-26: "Send proposal to the bake session".
Outcome: at Loading the game reads the walls' facts of the undiscovered world from one baked file. It works out only the rooms that differ for this character: found ways, changed openings, and the rooms beside them.
Evidence (Performance): two laptop starts on 7f443584cd spent 88.2 and 89.2 s in the wall facts, inside 261.5 and 262.2 s for the tiles (docs/plan/performance-track.md). Row 7 of docs/plan/bake-track.md; PERF.108 is closed and stays closed.

Design, proposed by the Bake session, open until Performance agrees:
1. One set of rules. The bake runs the game's own `ShellFacts.of` in a headless Godot step over every drawn room, with nothing found and no listed opening. No twin in Python.
2. One form. `WallColumns` (src/runtime/rooms/wall_columns.gd) gets the pair that writes itself as packed columns and fills itself from them. The step calls the first, the game the second; no second schema. Sorted room ids are the rows;
   sides, floors and own wears are lists of distinct records held once (ADR 0464 rules 13 and 14). About 17 MB raw, 0.8 MB packed, read in about 0.11 s (Performance's trial).
3. No cache. The step makes the whole file whenever an input changes, one pass over the map (28 s on one thread in Performance's measurement, shared between Godot shards).
4. No spoiler. The file says of a way that is not found only what the game shows without it: plain wall. A check reads the finished file for it.
5. No path beside it. The game's fill over all rooms at Loading goes; `ShellFacts.of` stays for the rooms that differ. A missing or older file fails the load by name, as with `WorldRows` (rule 11).

Split: Performance builds point 2 and the reading side (which rooms are forgotten and remade after a find, a listed opening, a live edit). The Bake session builds the step, its inputs in the recipe, the export and the check. Both land together with one bake.
Constraints: ADR 0464, ADR 0525, docs/contracts/bake-rules.md. Not in scope: the rest of the 262 s, the ground of a room.

Fact and owner: `room_shell.facts`, owner `ShellFacts`, unchanged.

## Acceptance

- For every drawn room the file gives exactly what `ShellFacts.of` works out with nothing found; after a secret is found, and after an opening is listed, the changed rooms and their neighbours are right again and no other row moves.
- No unfound way can be told from the file.
- The laptop's Loading spends at most 2 s in the wall facts; memory is no higher than today.
- Seconds the step adds to a bake, and which changes wake it, stand here.

## Validation

Fast: a parity smoke over the whole map, tests/fill_facts_wait_smoke.gd, tests/test_bake_recipe.py.
Deeper: the next bake, then one laptop start measured by Performance.

## Decisions and evidence

- 2026-12-26, the Bake session: Godot step instead of Python, because a second set of wall rules would have to be kept equal for ever.

## Handoff / resume

Updated: 2026-12-26 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: Performance agrees or corrects the design, then builds point 2
Blockers / unverified: whether the 88 s overlap other loading work, so that less than 88 s are won
