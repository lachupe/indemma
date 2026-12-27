---
id: "PERF.289"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"scenario": "No unjoined cave web group after map replacement or exit with unused results."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "props_smoke with unused and consumed jobs"
deep_check: "Compare normal exit, planned quit, map replacement and startup cancellation with shell work pending."
implementers: ["Performance neighbours"]
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-27", "sha": "4008e0032357", "verdict": "land", "check": ["props_smoke"], "remaining": "The timings the acceptance asks for", "source": "<storage>/topics/performance-split-1227/review-small-four.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"}
---

# PERF.289 — Drain unused cave web worker groups on map replacement and shutdown

## Goal and scope

On 27 December the player asked “Go on with all 5, parallel workers. Align with the bake and laptop performance sessions so we don't duplicate the work. Still no tests or bakes on arch for now.”

Join unused cave web groups before replacing a map and during ordinary shutdown. Keep a local desk reference until registration finishes. Preserve seat choices and avoid opening a shell for cleanup.

The existing owner is props.web_seat in CaveWebSeats.

## Acceptance and validation

Leave one result unused. Verify its group and desk are cleared. Check the original warning separately because its source remains uncertain.

## Progress

Local branch perf/web-drain-1227 at 4008e00323. Static inspection only. Execution, measurements and landing await the end of the Arch hold.

## Independent review 2026-12-27 · 4008e0032357 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: 4008e0032357
- verdict: land
- check: props_smoke
- remaining: The timings the acceptance asks for
- source: <storage>/topics/performance-split-1227/review-small-four.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8
