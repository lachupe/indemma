---
id: "PERF.225"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "shader cache worker"
verification: {"measurement": "a live session on the laptop: no rewrite of the pipeline cache file in play and one at most at the quit"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "warmup_default_smoke, shader_warmup_smoke"
deep_check: "the player's next live session on the laptop; pipeline_cache_smoke@mobile on the test machine"
implementers: ["fe32b205-4b57-4341-aefa-1056c65ffa0d", "shader cache worker"]
stage: "in-progress"
branch: "fix/perf-225-shader-cache-in-play"
worktree: "perf-shader-cache-writes-1226-d45e63"
assignment: {"session": "fe32b205-4b57-4341-aefa-1056c65ffa0d", "name": "shader cache worker", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-shader-cache-writes-1226-d45e63", "branch": "fix/perf-225-shader-cache-in-play", "started": "2026-12-26T11:51:13Z"}
---

# PERF.225 — Freezes in play: the whole shader pipeline cache is rewritten after entering a new place
## Goal and scope

Request: the user, 2026-12-26: "Again, shaders are not compiled. I just left blue mountains and went outside." and "Ignore the
ram issue, all the locking happens when the shaders compile". They then chose to have all three causes fixed; this is the first.
Outcome: the whole pipeline cache file is not rewritten in ordinary play. One rule on every adapter: saves in chunks of 64 MB
while a start lasts, none during play, one save at the quit and only when pipelines were made since the last save.
A crash or a kill may lose the pipelines made since the last save; that is accepted.
Constraints: ADR 0478 (the stamp only over a saved cache, FIX.1009), FIX.190 (a whole cache file at the quit).

## Acceptance

- After the start settles the engine's save chunk is never reached, so entering a new place rewrites nothing.
- A quit after pipelines were made asks the engine for one save; a quit with none made asks for none.
- The cache file is whole after the quit.

## Validation

Smokes `warmup_default_smoke` and `shader_warmup_smoke`. Live: the player's next session shows no `pipelines.*.cache` rewrite in play.

## Decisions and evidence

Proved on the laptop 2026-12-26, 12:38:42-12:39:01 (Mobile, Intel): four full rewrites of 467-476 MB, seven long frames up to
3.4 s, resident memory down 1.2 GB. Not separated: the lock, the disk and the eviction.
Cause: the project's save chunk of 0.25 MB came back once the start settled.

## Handoff / resume

Updated: 2026-12-26
Next action: implementation.
