---
id: "PERF.290"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce repeated props.slot sampling with identical placements and RNG state."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "props_placed_smoke with water edges and occupancy changes"
deep_check: "Compare first and repeat costs and placements on identical room walks."
implementers: ["Performance neighbours"]
landed: "78297fa66e0d 2026-12-28"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Rented machine comparison, 28 December

On a synthetic shelf with occupancy changes the first floating placement took 9.871 ms before and 6.655 ms with reuse. The second took 9.844 and 0.689 ms with median water reads dropping from 8,450 to zero. Five successive positions and RNG states matched for all ten seeds. Alternating headless trials on c91f3b692b, warmed medians. These are isolated costs. Full startup and gameplay remain unverified. Method and logs in storage/topics/crowd-native-1227/prod/paired-results-1228.md.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
