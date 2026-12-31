---
id: "BAKE.159"
kind: "bake"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"test": "a changed table read at an import makes the entry again"}
topic_plan: "self"
fast_check: "tests/test_bake_rules_page.py"
deep_check: "next normal bake"
implementers: ["ff77d8ed-d1ad-58d4-92e5-1f90847e2494"]
review: {"reviewer": "fresh-reviewer-1230", "model": "Claude Opus", "day": "2026-12-30", "sha": "92a259760f", "verdict": "land", "check": ["test_bake_speedups.py", "test_bake_rules_page.py"], "source": "<storage>/bake-improve-1230/review/VERDICT-KEPT.md", "topic": {}, "recorded_by": "ff77d8ed-d1ad-58d4-92e5-1f90847e2494"}
user_word: {"quote": "Close", "day": "2026-12-31", "source": "chat, session Performance tickets; the question was: May I close the bake tickets BAKE.137, BAKE.159, BAKE.224 and BAKE.247?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.159 — The kept pictures of the far land record their making in a way of their own, without the files read at an import

## Goal and scope

Request: the user, 2026-12-21: "Make sure to state exact rules in the documents for bake code, steps etc." and "Change detection - does it work?"
Found by the second review of BAKE.154 (`<storage>/bake-review-1221/checks/review/REVIEW-154b.md`, point 1).

The land step keeps the ground of Arda around the mapped land (two entries, `bake/land/arda_cache.py`, `_fetch()`). It records what made an entry with `code_ran.span()`, not with `making()`
(`bake/shared/surface_resume.py`), the one way of rule 4.9 in `docs/contracts/bake-rules.md`. So an entry names the code it ran and no data file, and one that is read back hands on its code only.

No old picture comes of it today: the only table its making takes is `data/vocab/terrain_kinds.json`, through `WATERY` in `bake/land/warp.py`, and its value stands in the entry's key (`fit_reads()`). The next table somebody
reads there would be missed, and no test would say so: `test_bake_rules_page.KeptResults` looks for data records only.

Outcome: the entry is made and read back as every other kept result: `making()`, `reads.unchanged()`, `reads.hand_on()`. The test also finds a kept result that records its code alone.
Not in scope: moving these entries from their folder into the piece store (FEAT.586).

Depends on: BAKE.154 (landed first). Constraints: ADR 0459, ADR 0525, rules 4.1 and 4.9.

Fact and owner: none changes.

## Acceptance

- An entry names every data file its making used, also one read at an import; a changed one makes it again.
- A bake that reads the entry back names the same files as the bake that made it.
- `test_bake_rules_page.KeptResults` fails for a kept result that is recorded another way.

## Validation

Named checks: `test_bake_rules_page.py` (`KeptResults`), a test of `arda_cache` with a made-up table read at an import.
The first bake makes both entries once more.

## Decisions and evidence

- 2026-12-22, Bake session: a ticket of its own and not part of BAKE.154, because nothing is stale today.

## Handoff / resume

Updated: 2026-12-22 10:17 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: together with the move of these entries into the piece store, or before it as a small branch
Blockers / unverified: none

## Independent review 2026-12-30 · 92a259760f · fresh-reviewer-1230

- reviewer: fresh-reviewer-1230
- model: Claude Opus
- day: 2026-12-30
- sha: 92a259760f
- verdict: land
- check: test_bake_speedups.py, test_bake_rules_page.py
- source: <storage>/bake-improve-1230/review/VERDICT-KEPT.md
- recorded_by: ff77d8ed-d1ad-58d4-92e5-1f90847e2494

## Closed by the user, 2026-12-31

> Close

Source: chat, session Performance tickets; the question was: May I close the bake tickets BAKE.137, BAKE.159, BAKE.224 and BAKE.247?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
