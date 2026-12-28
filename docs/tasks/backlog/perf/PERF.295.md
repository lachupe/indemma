---
id: "PERF.295"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Remove only the idle transition after both confirmed trusted replay draws"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke"
deep_check: "Controlled marker steps, compare observed restart traces"
review: {"reviewer": "Codex GPT-6 /root/review294", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "2c4d3ebbb993", "verdict": "land", "check": ["shader_warmup_smoke"], "measured": "Warmup smoke 270 checks. First marker 4 ticks with one undrawn tick, 2 required draws and transition directly to ATTACH. One idle tick removed per trusted intermediate batch, 111 and 116 for historical batch counts. Not elapsed wall time.", "source": "storage/perf/cache-cave-1228/review.md, results.md, finalgate.log", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "handed-over"
branch: "perf/cache-cave-1228@2c4d3ebbb99321cc171f2cf34a09200dbfaa4ada"
worktree: "mume3d-cache-cave-1228"
stage_note: "Pushed and gated, 6/6 and 12 Python modules. Three renderer draws, numerical check, independent review. storage/perf/cache-cave-1228/results.md."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-cache-cave-1228", "branch": "perf/cache-cave-1228@2c4d3ebbb99321cc171f2cf34a09200dbfaa4ada", "started": "2026-12-28T01:46:17Z"}
---

# PERF.295 — Leave the trusted replay marker on its last required draw
## Goal and scope

User, 2026-12-28

Keep going. Find out why we lose cache reuse on startup and how much we can save there. And investigate that 13.6% cave rock regression. Build, test, land.

Are all the other improvement landed or ready to land?

Outcome: Account for repeated requests, shader misses and time spent in the replay stages. Remove a redundant frame only between trusted batches. Keep previous coverage and cold protection.
Depends on: the trusted replay path of PERF.272. Narrow step towards PERF.230, which still owns full start comparisons.
Constraints: Preserve ADRs 0478, 0536 and 0539. No skipping draws, pauses or final proof.
Fact and owner: start.warm_kinds, WarmKindsCensus. ShaderWarmup owns batch sequencing.

## Acceptance

- Trace a warm restart and distinguish cache misses from pipeline requests. Report the removed frame count separately from elapsed savings.
- Never advance on an undrawn marker. Wait for the same two drawings. Leave final, cold and traced checks intact.

## Validation

shader_warmup_smoke controlled marker and frame checks. Review against recorded laptop restarts.

## Independent review 2026-12-28 · 2c4d3ebbb993 · Codex GPT-6 /root/review294

- reviewer: Codex GPT-6 /root/review294
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 2c4d3ebbb993
- verdict: land
- check: shader_warmup_smoke
- measured: Warmup smoke 270 checks. First marker 4 ticks with one undrawn tick, 2 required draws and transition directly to ATTACH. One idle tick removed per trusted intermediate batch, 111 and 116 for historical batch counts. Not elapsed wall time.
- source: storage/perf/cache-cave-1228/review.md, results.md, finalgate.log
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
