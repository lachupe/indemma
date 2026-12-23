---
id: "FIX.1427"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "mume-9f"
worker_size: "small"
verification: {"test": "A Bridge Street laid on another room warns once in both languages"}
topic_plan: "self"
fast_check: "test_shared_place.py"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "3ba8f5ad5738", "verdict": "land", "check": ["test_layout_spaces.py"], "source": "<storage>/topics/bugfixing-1223/review-1427.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5"
worktree: "mume3d-bf-1427"
stage_note: "In the Bugfixing group for the next bake, handed to Bake. Reviewed LAND."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1427", "branch": "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5", "started": "2026-12-23T23:56:46Z"}
---

# FIX.1427 — The shared-cell warning stops excusing rooms by the word bridge in their names

## Goal and scope

Filed from FIX.1353 on the adviser's word (2026-12-22): dropping the name test is a second change, to be made only after the rule ran
clean on the map edits' package world.

`clash()` in `bake/layout_py/space_nesting.py` and in `tools/found_gd/layout/space_nesting.gd` excuses any two rooms in one cell when one
has "bridge" in its name, so a "Bridge Street" laid on another room is silent. The rule (fact `layout.shared_place`) already knows
bridges and decks from the layout.

Proven by running on the base of 2026-12-22: without the name test the shipped layout and the one with the held pier edit have no warning.

## Acceptance

- The row "a street named after a bridge on another room" of `tests/fixtures/parity/shared_place.json` warns once, in both languages.
- The layout with the map edits' package of that day has no warning before the name test goes.
- The fact row no longer names the exception.

## Validation

tests/test_layout_spaces.py, tests/layout_order_smoke.gd, tests/big_places_smoke.gd

## Handoff / resume

## Independent review 2026-12-23 · 3ba8f5ad5738 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 3ba8f5ad5738
- verdict: land
- check: test_layout_spaces.py
- source: <storage>/topics/bugfixing-1223/review-1427.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
