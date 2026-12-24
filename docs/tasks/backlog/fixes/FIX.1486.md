---
id: "FIX.1486"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "a list with a misspelt set-up line stops before its first view and verify_capture.sh exits non-zero (tests/test_verify_capture_runs.py)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/test_verify_capture_runs.py"
deep_check: "none: a tool's own check, no picture involved"
landed: "7b5b5bfcce8b 2026-12-24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a DeepSeek worker led by the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["capture_setup_smoke"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "7b5b5bfcce8b 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1486 — A capture run goes on after a refused set-up line: a misspelt @hide layer hides nothing and the run still shoots every view
## Goal and scope

Request: FIX.1478 review r2 (2026-12-22, finding R2-7, <storage>/topics/shaders-1221/1478-review-r2.md): a misspelt `@hide` layer only gets an error reply; the run carries on and shoots every view with nothing hidden, so a proof pair wastes a GPU run before anyone sees it.
Outcome: tools/capture_console.gd serve() stops the run when a set-up line before the first `#view` replies `ok: false`; tools/verify_capture.sh reports it as a failed run. No change to commands sent after the first view.
Depends on: FIX.1478 (the layers and `@hide`).
Constraints: tools only; the capture console stays the one source of truth for what a set-up line means.

Fact and owner: none (a tool's behaviour).

## Acceptance

- A list with `@hide figurez` stops before its first view with the refused line named, and verify_capture.sh exits non-zero.
- A list whose set-up lines are all accepted runs as before.

## Validation

Fast: tests/test_verify_capture_runs.py. Deep: none needed (a tool check).

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from FIX.1478's review r2; the proof chain checks the log for refused lines meanwhile.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: pick up after FIX.1478 lands.
Blockers / unverified: none

## Independent review 2026-12-23 · 7fe4c002ff36 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 7fe4c002ff36
- verdict: land
- check: capture_setup_smoke, test_verify_capture_runs.py
- source: <storage>/topics/bugfixing-1223/review-tools.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: capture_setup_smoke
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
