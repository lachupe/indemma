---
id: "FIX.1320"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Identify shaders in the last interrupted group without guessing the failing pipeline"}
topic_plan: "self"
fast_check: "Shader request identity and ordered progress in shader_warmup_smoke"
deep_check: "Exercise Graphics Apply and inspect real off-screen start log"
landed: "4abc9a6458bd 2026-12-21"
implementers: ["01a29441-bbf4-7c72-bbb1-c6cbe8893473", "Coordinator"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "4abc9a6458", "verdict": "land", "check": ["shader_warmup_smoke", "watchdog_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "4abc9a6458bd 2026-12-21", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1320 — Record shader warm-up progress for GPU failures
## Goal and scope

User, 2026-12-21

> Addition needed, shader compilation fails on integrated AMD gpu. Minimal config works, bigger one does not. We need report or a way to understand from the logs - which shader was compiled

Record startup and Graphics Apply shader work in the existing player logs, including a failure during warm-up. Keep the warm-up queue, cache policy and renderer choices intact under ADRs 0419, 0420 and 0429.

## Acceptance

- Identify GPU, graphics features, shader resource or generated key and mesh variant in order before submission, including the final interrupted batch.
- Distinguish requests from observed compiler progress. Do not equate the last request with a driver failure or claim individual GPU completion.
- Keep diagnostics usable after a failed start. No raw shader sources, character data or per-frame logging during play.

## Validation

Test startup and Apply with shader_warmup_smoke and feature warm-up checks. Compare log order and inspect a real off-screen run. Integrated AMD reproduction requires that adapter.

## Decisions and evidence

The available pipeline counters are aggregate. Preserve the ordered request context and provide an isolated diagnostic mode.

## Note 2026-12-21

Board 4155f5f58209. Omen reports a kernel OOM kill on Linux, AMD Radeon 740M integrated with RADV, Forward+ selected over suggested Mobile Laptop. 21673112 kB anonymous RSS at termination, 28.5 GiB RAM. Progress 72, Minimum works. Include resident, peak and available memory. Track Escape separately in FIX.1321.

## Note 2026-12-21

User 2026-12-21: Anyways, put enough debug information in the log, so that we could trace the process. We should have the GPU data in the logs as well, right - some things like how many textures are enabled etc?

## Note 2026-12-21

Forward+ RTX 3060 Ti Apply 375 checks passed. Sky 2/2, water_reach 3/2, water_surface 1/1 reported along with device limits, texture settings, video/texture/buffer and process memory. Watchdog abrupt kill and crash 23 checks passed. Headless warmup 94 passed. Cold GPU test hit 2000-frame limit at 30 fps then completed uncapped; retesting with shared shader cache and 12 fps. Verify default logs in staged export.

## Independent review 2026-12-22 · 4abc9a6458 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 4abc9a6458
- verdict: land
- check: shader_warmup_smoke, watchdog_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
