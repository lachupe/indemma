---
id: "PERF.290"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce repeated props.slot sampling with identical placements and RNG state."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "props_placed_smoke with water edges and occupancy changes"
deep_check: "Compare first and repeat costs and placements on identical room walks."
implementers: ["Performance neighbours"]
landed: "27223a49f651 2026-12-27"
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-27", "sha": "f69be383046a", "verdict": "land", "check": ["props_placed_smoke"], "remaining": "The timings the acceptance asks for", "source": "<storage>/topics/performance-split-1227/review-small-four.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "landed": "27223a49f651 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: The timings the acceptance asks for; the measured number \u00b7 planned: measurement \u00b7 Reduce repeated props.slot sampling with identical placements and RNG state."
---

# PERF.290 — Reuse water samples for repeated floating props in one room build

## Goal and scope

On 27 December the player asked “Go on with all 5, parallel workers. Align with the bake and laptop performance sessions so we don't duplicate the work. Still no tests or bakes on arch for now.”

Reuse the most recent matching water grid within one room build. Preserve preferred points, seeded shuffling, live occupancy checks and the footprint test.

The existing owner is prop.afloat in PropSlots.floating_slot.

## Acceptance and validation

Compare placement, RNG state and sample counts on repeated and changed footprints, then measure the first scan and subsequent calls separately.

## Progress

Local branch perf/float-water-1227 at f69be38304. Static inspection only. Execution, measurements and landing await the end of the Arch hold.

## Independent review 2026-12-27 · f69be383046a · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: f69be383046a
- verdict: land
- check: props_placed_smoke
- remaining: The timings the acceptance asks for
- source: <storage>/topics/performance-split-1227/review-small-four.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8
