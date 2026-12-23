---
id: "FIX.1143"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "mume-9f"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "1098ec1a35", "verdict": "land", "check": ["test_move_paths.py"], "source": "<storage>/topics/bugfixing-1223/review-tools3.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a DeepSeek worker led by the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-batch-1223@f67f6b50748118240a0ccfbe47d10bab1fc2d60c"
worktree: "mume3d-bf-tools2"
stage_note: "In the batch fix/bugfixing-batch-1223; reviewed LAND; gate passed 2026-12-23 (15 smokes, 26 Python modules)."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-tools2", "branch": "fix/bugfixing-batch-1223@f67f6b50748118240a0ccfbe47d10bab1fc2d60c", "started": "2026-12-23T19:39:14Z"}
---

# FIX.1143 — moved_paths.json: flatten the two-step alias chains to their final paths
## Goal and scope

`tools/moved_paths.json` maps an old path to the path it moved to; `tools/move_paths.py` substitutes each old path once and follows
no chain. 78 entries name a path that itself moved later (src/core/X -> src/shared/core/X -> src/runtime/core/X, src/map/X ->
src/shared/map/X -> tools/found_gd/..., tools/bake/verify.py -> bake/verify.py -> bake/tools/verify.py ...): a late branch carrying
the oldest spelling is rewritten to a path that no longer exists. The 13 shader aliases of the same kind were pointed at their final
paths in the shader move (merged 9656eff234, Codex SHOULD on 04e4541776).

Root cause: a move appends its entries and leaves the older entries that name its old paths as they were.

Fact and owner: none (a tool's record of moves, no bake fact).

## Acceptance

- Every value in moved_paths.json is a final path: no value is also a key; each old path keeps its entry (late branches still need it).
- A new move cannot bring a chain back: move_paths.py, when the map gains an entry old -> new, repoints the older entries whose value
  is `old` to `new`, and a check forbids a value that is a key (ratchet at 0).

## Validation

`python3 -m unittest tests/test_move_paths.py` (or the test that holds the map's rule); `tools/move_paths.py --dry-run` on a branch.

## Decisions and evidence

Bake reshaping, 2026-12-14: records only, with the next records branch.

## Handoff / resume

Updated: 2026-12-14 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: flatten the 78 chains, add the repointing and the check
Blockers / unverified: none

## Independent review 2026-12-23 · 1098ec1a35 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 1098ec1a35
- verdict: land
- check: test_move_paths.py
- remaining: move_paths.py --dry-run still stops at src/core/data_root.gd, an older fault with its own ticket
- source: <storage>/topics/bugfixing-1223/review-tools3.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-23 · 1098ec1a35 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 1098ec1a35
- verdict: land
- check: test_move_paths.py
- source: <storage>/topics/bugfixing-1223/review-tools3.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
