---
id: "FIX.2050"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"test": "Every fake save joined before warm-up test teardown."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke with clean process exit"
deep_check: "Shared runner with log checked beyond the last result"
review: {"reviewer": "Claude Opus 5.6 13095996", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "73460477fd", "verdict": "land", "check": ["shader_warmup_smoke"], "source": "storage/perf/sky-reuse-1227/review-exit.md, storage/perf/sky-reuse-1227/solo.log and storage/perf/sky-reuse-1227/group.log", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/sky-reuse-1227@73460477fd"
worktree: "mume3d-sky-reuse-1227"
stage_note: "Official PLEASE LAND request 6bebfc013c36 from Shaders, 7/7 gate, 23 Python modules, all three drawn renderer checks, simulated save shutdown clean isolated and shared. No holds. See storage/perf/sky-reuse-1227/results.md."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-sky-reuse-1227", "branch": "perf/sky-reuse-1227@73460477fd", "started": "2026-12-27T14:18:10Z"}
---

# FIX.2050 — Finish simulated pipeline saves before the shader warm-up smoke exits
## Goal and scope

User, 2026-12-27 · “Keep going. Let Performance handle the freeze. I am still curious why we need to compile shaders every time. Can we cache more of it? And look for other expensive shaders we can simplify. Build, test, land.”

During PERF.262 verification the warm-up smoke aborted at teardown twice after its last assertion. Both traces identify task 25, a fake engine save from queued_write. The test owns simulated writes. Finish them before tearing down the fixture and leaving the test. Preserve the seal timing scenarios and real game behaviour.

## Acceptance

- Join every simulated save exactly once before test exit. Keep all existing checks.
- Exit cleanly both in isolation and under the shared runner.

## Validation

shader_warmup_smoke with cache disabled. Inspect the process exit and shared log after the last result.

## Decisions and evidence

See storage/perf/sky-reuse-1227/crash.md. The gate can reuse a test whose assertions finished before the shared runner crashed.

## Independent review 2026-12-27 · 73460477fd · Claude Opus 5.6 13095996

- reviewer: Claude Opus 5.6 13095996
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 73460477fd
- verdict: land
- check: shader_warmup_smoke
- source: storage/perf/sky-reuse-1227/review-exit.md, storage/perf/sky-reuse-1227/solo.log and storage/perf/sky-reuse-1227/group.log
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
