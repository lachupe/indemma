---
id: "FIX.1157"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"test": "Two found layers with different skies: compiling with either uses its own answer and reads nothing of the other"}
topic_plan: "self"
fast_check: "test_land_compile_found_layer_sky.py"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "7e648aed29f5", "verdict": "land", "check": ["test_land_compile_found_layer_sky.py"], "source": "<storage>/topics/bugfixing-1223/review-1157.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5"
worktree: "mume3d-bf-1157"
stage_note: "In the Bugfixing group for the next bake, handed to Bake. Reviewed LAND."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1157", "branch": "fix/bugfixing-bake-1224@c1f8fc92f97a207eb6070ddd837dace134eeeaa5", "started": "2026-12-23T23:56:35Z"}
---

# FIX.1157 — Use the selected found layer for sky when compiling land from an alternate map

## Goal and scope

When world_bake receives --found for a separate map, land compilation should use that same layer for sky.
The room.sky owner is tools/found_gd/rooms/sky_rule.gd:sky. Keep bake/inputs/sky.py as the reader of recorded skies.

## Acceptance

- Give two found layers different recorded skies for one synthetic room. Compiling with either layer uses its
  answer and records no read of the other layer.
- Keep the ordinary default when no alternate layer is supplied.

## Validation

Exercise bake/surface/land_compile.py compile_into through tools/land_world.py load with a small map and
two found inputs. Run test_sky_parity and test_warm_read_back and the ordinary quick gate.

Named checks: tests/test_sky_parity.py and tests/test_warm_read_back.py keep passing; a new test: test_land_compile_found_layer_sky.py (to be written by the fix: two found layers with different skies for one synthetic room, each compile uses its own layer's answer).

## Decisions and evidence

During the tests review on 2026-12-15 a trace at 363a4d9ee7 showed that land_compile passes found into
read_drawn but calls load with just the map. Its sky.stamp then reads data/overlays/found.json, even with
an explicit scratch --found. The warm-read fixture now supplies its own sky input to keep that test isolated.

## Handoff / resume

Open at discovery. Check the call chain above without the fixture's patch and propagate the caller's choice.
The effect on a shipped bake with default inputs has not been measured.

## Independent review 2026-12-23 · 7e648aed29f5 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 7e648aed29f5
- verdict: land
- check: test_land_compile_found_layer_sky.py
- source: <storage>/topics/bugfixing-1223/review-1157.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
