---
id: "PERF.236"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce CPU with identical delivery. Report frame lookup, sort time, first useful wave, memory and total loading."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "side_fill_smoke and side_dial_smoke with permuted and missing frames, equal priorities and requeues."
deep_check: "full queue order comparison over stationary waves, moves, dial changes, jumps and negative coordinates."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "cd96a57336ea 2026-12-28"
review: {"reviewer": "landcheck", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "77ef08824678", "verdict": "land", "check": ["side_fill_smoke", "side_dial_smoke", "architecture_smoke"], "measured": "Setup 5.310 to 1.981 ms, selection 249.514 to 114.153 ms, 52064 bytes of temporary distances. First wave 371 ms in the busy run.", "remaining": "No matched startup or laptop timing. Investigate shutdown warning separately.", "source": "storage/topics/crowd-native-1227/prod/landing-review-77ef.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "cd96a57336ea 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.236 — Reuse frame lookups and unchanged priorities in the side tile queue
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

SideFill.start searches a frame name per tile. The local 6,494 tiles share identical frame headers, but other inputs can differ. Compare headers once and map names once on mismatch. Measure keeping the sorted queue suffix across waves while aim and membership stay unchanged. Existing directories can provide contiguous ranges by frame and storey.

## Acceptance

- Preserve missing-frame handling, exact priority ties and first useful wave. Rebuild on aim changes, requeue or dial changes. Camera priority stays live. Match by frame name and transformed bounds, never assume common numeric IDs or tile size.
- Reduce CPU with identical delivery. Report frame lookup, sort time, first useful wave, memory and total loading.

## Validation

- Fast check with side_fill_smoke and side_dial_smoke with permuted and missing frames, equal priorities and requeues.
- Deeper check with full queue order comparison over stationary waves, moves, dial changes, jumps and negative coordinates.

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
- check: side_fill_smoke, side_dial_smoke, architecture_smoke
- measured: Setup 5.310 to 1.981 ms, selection 249.514 to 114.153 ms, 52064 bytes of temporary distances. First wave 371 ms in the busy run.
- remaining: No matched startup or laptop timing. Investigate shutdown warning separately.
- source: storage/topics/crowd-native-1227/prod/landing-review-77ef.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
