---
id: "FIX.1904"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "AGY mapedits+fixes"
verification: {"scenario": "Starting through run.sh or the launcher while pipelines.*.cache is newer than 60 s and shorter than its header waits up to 30 s until complete before starting Godot"}
topic_plan: "self"
fast_check: "pipeline cache startup wait unit test"
deep_check: "landing gate"
review: {"reviewer": "393c27ee-40f9-4693-a267-8b09d4b3f46f", "model": "inherit", "day": "2026-12-27", "sha": "39bb347a3a", "verdict": "land", "check": ["test_pipeline_cache_check.py", "test_launcher_export.py", "launcher_run_smoke"], "source": "FIX.1904 independent review subagent 393c27ee-40f9-4693-a267-8b09d4b3f46f (2026-12-27)", "topic": {}, "recorded_by": "a9a91e17-df8f-46ad-abdc-539d15cf2989"}
implementers: ["AGY mapedits+fixes", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
stage: "handed-over"
branch: "fix/1904-cache-startup-wait-1227@39bb347a3a"
worktree: "mume3d-fix-1904"
stage_note: "Smokes and landing gate passed; run.sh wakes 8f/8g/8t once"
assignment: {"session": "a9a91e17-df8f-46ad-abdc-539d15cf2989", "name": "AGY mapedits+fixes", "machine": "archalpha", "worktree": "mume3d-fix-1904", "branch": "fix/1904-cache-startup-wait-1227@39bb347a3a", "started": "2026-12-27T09:26:07Z"}
---

# FIX.1904 — A second start while the old game still writes the pipeline cache can begin with an empty cache
## Goal and scope

Request: the Performance session, 2026-12-26, from the second review of PERF.225 (review finding, not a request of the user's).
Outcome: starting the game again while the old one still writes the pipeline cache does not begin with an empty cache. Not
built here. Remedy to weigh: run.sh and the launcher wait, before the engine starts, while a `pipelines.*.cache` changed in the
last 60 s is shorter than its header says, at most 30 s (`QuitExit.caches_being_written` is that test). No script runs before
the engine reads the file, so a start by hand, or during the engine's copy, is not covered.
Depends on: PERF.225.
Constraints: FIX.190 (a whole cache file at the quit).

Fact and owner: render.pipeline_cache_saved (PipelineCacheSeal).

## Acceptance

- A start through the launcher or run.sh during the old game's write reads the whole file.

## Validation

To be named when routed.

## Decisions and evidence

From code (review of d9d4147878): the engine reads the file at device start, finds it short and begins empty. By the time the
stamp is judged the old game has finished the file, so the stamp matches and the start is called warm with an empty cache; its
quit writes the smaller cache over the good one. The write takes about 3-4 s, from about 4 s after the close (timing inferred).

## Handoff / resume

Updated: 2026-12-26
Next action: triage.
Blockers / unverified: the timing is inferred, not run.

## Independent review 2026-12-27 · 39bb347a3a · 393c27ee-40f9-4693-a267-8b09d4b3f46f

- reviewer: 393c27ee-40f9-4693-a267-8b09d4b3f46f
- model: inherit
- day: 2026-12-27
- sha: 39bb347a3a
- verdict: land
- check: test_pipeline_cache_check.py, test_launcher_export.py, launcher_run_smoke
- source: FIX.1904 independent review subagent 393c27ee-40f9-4693-a267-8b09d4b3f46f (2026-12-27)
- recorded_by: a9a91e17-df8f-46ad-abdc-539d15cf2989
