---
id: "PERF.262"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "Read each file once per pass without changing valid cache keys."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Count reads and compare saved hashes"
deep_check: "shader_warmup_smoke with partial reuse and missing files"
review: {"reviewer": "Claude Opus 5.6 f21a9b06 and 13095996 (test delta)", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "73460477fd", "verdict": "land", "check": ["shader_warmup_smoke", "test_shader_materials.py"], "measured": "564 to 137 reads, 17.224 to 12.385 ms median, all 76 entries and aggregate unchanged.", "source": "storage/perf/sky-reuse-1227/review-exit.md carries 25ec32cbba to this tip. storage/perf/sky-reuse-1227/delta.md lifts previous hold. storage/perf/sky-reuse-1227/scan.log and tests/", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/sky-reuse-1227@73460477fd"
worktree: "mume3d-sky-reuse-1227"
stage_note: "Official PLEASE LAND request 6bebfc013c36 from Shaders, 7/7 gate, 23 Python modules, all three drawn renderer checks, simulated save shutdown clean isolated and shared. No holds. See storage/perf/sky-reuse-1227/results.md."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-sky-reuse-1227", "branch": "perf/sky-reuse-1227@73460477fd", "started": "2026-12-27T14:18:08Z"}
---

# PERF.262 — Read each shader and include once when proving restart cache reuse
## Goal and scope

User, 2026-12-27 · “Keep going. Let Performance handle the freeze. I am still curious why we need to compile shaders every time. Can we cache more of it? And look for other expensive shaders we can simplify. Build, test, land.”

ShaderCatalogue currently reads every shader to check the whole stamp, then reads them again and follows shared includes separately for each root. Cache the source only for this check, with no change to GPU replay, cache trust or startup pacing (0478, 0536, 0561). Performance owns the freeze.

## Acceptance

- One directory walk and one read per file within a scan. Keep the aggregate and per-kind keys compatible with saved stamps.
- Edits between scans must still invalidate dependent kinds. Unreadable includes must never certify a shader.

## Validation

shader_warmup_smoke with shared and nested includes, repeat edits, missing sources and fixed reference hashes.

## Decisions and evidence

Measure reads separately from driver compilation. No new persistent cache.

## Independent review 2026-12-27 · 73460477fd · Claude Opus 5.6 f21a9b06 and 13095996 (test delta)

- reviewer: Claude Opus 5.6 f21a9b06 and 13095996 (test delta)
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 73460477fd
- verdict: land
- check: shader_warmup_smoke, test_shader_materials.py
- measured: 564 to 137 reads, 17.224 to 12.385 ms median, all 76 entries and aggregate unchanged.
- source: storage/perf/sky-reuse-1227/review-exit.md carries 25ec32cbba to this tip. storage/perf/sky-reuse-1227/delta.md lifts previous hold. storage/perf/sky-reuse-1227/scan.log and tests/
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
