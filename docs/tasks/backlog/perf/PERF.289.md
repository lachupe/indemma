---
id: "PERF.289"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No unjoined cave web group after map replacement or exit with unused results."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "props_smoke with unused and consumed jobs"
deep_check: "Compare normal exit, planned quit, map replacement and startup cancellation with shell work pending."
implementers: ["Performance neighbours"]
landed: "78297fa66e0d 2026-12-28"
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-27", "sha": "4008e0032357", "verdict": "land", "check": ["props_smoke"], "remaining": "The timings the acceptance asks for", "source": "<storage>/topics/performance-split-1227/review-small-four.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "landed": "78297fa66e0d 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Rented machine comparison, 28 December

Joining the final unused cave web group took 0.117 ms median across eleven jobs, 2.655 ms worst. All joined. No allocator warning in the rented measurements or combined gate props_smoke. Reproduce the original startup shutdown separately. Alternating headless trials on c91f3b692b, warmed medians. These are isolated costs. Full startup and gameplay remain unverified. Method and logs in storage/topics/crowd-native-1227/prod/paired-results-1228.md.

## Note 2026-12-28

Laptop 2026-12-28, main 6bd69ee953, 3 warm Mobile starts, no errors: no worker group warning. storage/topics/laptop-1228/RESULTS.md

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
