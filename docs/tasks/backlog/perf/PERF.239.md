---
id: "PERF.239"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce preparation CPU. Report scan, sort, batch visits, first useful wave, loading time, peak memory and added bytes separately."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "room_tiles_smoke with sparse slots, multiple families, ties and empty batches."
deep_check: "full-map queue and geometry batch parity across starts, kits and edited tiles. Check both room and side bounds after transforming frame and storey coordinates."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "cd96a57336ea 2026-12-28"
review: {"reviewer": "landcheck", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "77ef08824678", "verdict": "land", "check": ["room_tiles_smoke", "tile_store_smoke", "overlay_source_smoke"], "measured": "Median paired preparation 61.831 to 0.347 ms native or 24.431 ms script. 29866 room rows with exact parity. 626 MiB probe peak. No added map bytes.", "remaining": "No matched startup or laptop timing. Investigate shutdown warning separately.", "source": "storage/topics/crowd-native-1227/prod/landing-review-77ef.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "cd96a57336ea 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.239 — Reduce room tile regrouping, repeated sort decoding and ground batch scans
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

RoomFill.start regroups 29,864 local rows and decodes tile tuples in comparisons. Try decoding distances once per tile for the actual start. Compare the single scan with tile-to-row ranges and family masks from bake/tiles/pack.py. Separately test transient slot ranges in RoomSink.from_tile for already contiguous batches. Keep global room ID search and avoid a new file for batch lookup.

## Acceptance

- Retain exact login order, zero or multiple batches per room, overlay validation, tree kit and dial selection. Keep the one-pass grouping if cheaper. Treat wall facts and resource creation as separate costs.
- Reduce preparation CPU. Report scan, sort, batch visits, first useful wave, loading time, peak memory and added bytes separately.

## Validation

- Fast check with room_tiles_smoke with sparse slots, multiple families, ties and empty batches.
- Deeper check with full-map queue and geometry batch parity across starts, kits and edited tiles. Check both room and side bounds after transforming frame and storey coordinates.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.

## Independent review 2026-12-27 · 77ef08824678 · landcheck

- reviewer: landcheck
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 77ef08824678
- verdict: land
- check: room_tiles_smoke, tile_store_smoke, overlay_source_smoke
- measured: Median paired preparation 61.831 to 0.347 ms native or 24.431 ms script. 29866 room rows with exact parity. 626 MiB probe peak. No added map bytes.
- remaining: No matched startup or laptop timing. Investigate shutdown warning separately.
- source: storage/topics/crowd-native-1227/prod/landing-review-77ef.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Note 2026-12-28

Laptop 2026-12-28, main 6bd69ee953, 3 warm Mobile starts, no errors: whole package settles about 20 s sooner. Open: fill.room_tiles in the first-view frame rose from 1.5-1.9 to 2.0-2.7 s, cause unknown. storage/topics/laptop-1228/RESULTS.md

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
