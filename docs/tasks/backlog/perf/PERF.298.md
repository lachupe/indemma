---
id: "PERF.298"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Intel Mobile paired cold and warm runs with peak memory and DRAW counts"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "no_early_open_smoke, shader_warmup_smoke, warmup_default_smoke"
deep_check: "Inspect laptop timing, quiet barriers and memory after short waits"
review: {"reviewer": "Codex GPT-6 /root/review298", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "6623b22fb0cc", "verdict": "land", "check": ["warmup_default_smoke"], "measured": "Intel Mobile paired held pass 388.162 to 214.891 s, 575/575 each, peak +33 MiB, 0 DRAW requests, warm restart matched. One pair with unequal free memory. Gate 7/7 plus 12 Python modules.", "source": "storage/perf/cold-mobile-1228/review.md and storage/topics/laptop-1228/RESULTS.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "handed-over"
branch: "perf/cold-mobile-1228@6623b22fb0ccfe985114ce38a0f238a55d9c3f10"
worktree: "mume3d-cold-mobile-1228"
stage_note: "Independent LAND conditions met. 7 uncached tests and 12 Python modules. Handed to coordinator for next non-bake package."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-cold-mobile-1228", "branch": "perf/cold-mobile-1228@6623b22fb0ccfe985114ce38a0f238a55d9c3f10", "started": "2026-12-28T03:25:14Z"}
---

# PERF.298 — Enable measured two-round waits between Intel Mobile cold shader batches
## Goal and scope

Request: “Keep going. Find out why we lose cache reuse on startup and how much we can save there. And investigate that 13.6% cave rock regression. Build, test, land.” Then “I am off to sleep, make decisions yourself. Push this topic” (2026-12-28). Performance handed over the cold wait trial after its laptop pair.
Outcome: Enable measured pacing for light held batches on Intel Mobile. Leave the stamp, final proof and other devices alone.
Depends on: PERF.229
Constraints: ADR 0478 item 10 and 0561 item 4 revised by 0576 only for pacing.

Fact and owner: start.batch_through, src/runtime/render/compile_wait.gd:through

## Acceptance

- Hidden Intel Mobile uses two rounds between light cold batches. Other modes keep existing waits.
- Stuck second round times out without success. Running work remains protected. Preserve full barriers, note rules and unreadable-clock fallback.
- Record paired startup and memory evidence with limits.

## Validation

Laptop trial and deterministic startup tests.

## Independent review 2026-12-28 · 6623b22fb0cc · Codex GPT-6 /root/review298

- reviewer: Codex GPT-6 /root/review298
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 6623b22fb0cc
- verdict: land
- check: warmup_default_smoke
- measured: Intel Mobile paired held pass 388.162 to 214.891 s, 575/575 each, peak +33 MiB, 0 DRAW requests, warm restart matched. One pair with unequal free memory. Gate 7/7 plus 12 Python modules.
- source: storage/perf/cold-mobile-1228/review.md and storage/topics/laptop-1228/RESULTS.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
