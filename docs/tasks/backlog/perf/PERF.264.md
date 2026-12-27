---
id: "PERF.264"
kind: "perf"
status: "open"
priority: "P1"
track: "Hardening"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Measure linked GDExtension clearance including packing with exact ordered fallback parity."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Run crowd_smoke with native clearance enabled and unavailable, compare exact ordered points and final positions."
deep_check: "Compare fresh and cached combat and crowd layouts with and without native filtering on the same fixtures, then check laptop frame costs separately."
stage: "handed-over"
branch: "perf/native-room-1227@77ef088246"
worktree: "mume3d-native-prod-1227"
stage_note: "Reviewed production branch. 264 linked samples with zero mismatches. Fresh furnished placement 10.419 to 8.311 ms, combat 6.154 to 4.993 ms. Repeat 531 to 532.5 microseconds. The user's production request supersedes the earlier opt-in trial. No paired end-to-end startup claim. Loading probe reported a worker group at exit."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-native-prod-1227", "branch": "perf/native-room-1227@77ef088246", "started": "2026-12-27T19:27:57Z"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
review: {"reviewer": "landcheck", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "77ef08824678", "verdict": "land", "check": ["crowd_smoke", "native_fallback_smoke", "bridge_deck_crowd_smoke"], "measured": "264 linked samples with zero mismatches. Fresh furnished placement 10.419 to 8.311 ms, combat 6.154 to 4.993 ms. Repeat 531 to 532.5 microseconds. The user's production request supersedes the earlier opt-in trial.", "remaining": "No matched startup or laptop timing. Investigate shutdown warning separately.", "source": "storage/topics/crowd-native-1227/prod/landing-review-77ef.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
---

# PERF.264 — Batch crowd and combat clearance in the native room library
## Goal and scope

The user, 2026-12-27, “Implement the C++ crowd placement and investigate the rest.”
“Implement a POC, link, test”.

Use the existing room extension for one order-preserving pass over packed points, props and doors.
Keep the game responsible for live state, room policy and retry decisions. Preserve PERF.260 and ADR 0557.

## Acceptance

- Compare exact ordered points including duplicates, near-clearance boundaries and changed room state.
- With native code disabled, absent or older, keep the same valid positions and visible placements.
- Compare fresh and repeated layout, including conversion costs, against the same GDScript inputs.
- Keep the trial opt-in. The online performance session owns changes to size search and retries.

## Validation

Run crowd_smoke and compare the linked filter and script path on furnished and measured floors and fights.
Measure online laptop frames separately before making any claim about walking.

## Decisions and evidence

The Arch prototype is recorded in docs/plan/performance-track.md. Native sorting had small returns and stays out.

## Decisions and evidence

Opt-in proof of concept complete on local trial/crowd-native-1227 @653685a1ba. Independent review264 passed trial. 264 linked samples matched, 8171 crowd checks passed in each native and missing-library run. Fresh furnished placement 10.58 to 8.53 ms, ledge 13.41 to 10.78 ms. Arch storage/topics/crowd-native-1227/poc/ holds review.md, check.sh, results and verified incremental bundle. No production landing requested. Real laptop verification outstanding.

## Decisions and evidence

User 27 Dec: “Prepare the C++ crowd placement for production and implement tile preparation as the second module. Align with the laptop performance session.” Supersedes opt-in-only scope. Enable by default on capable native bands, preserve script fallback, allow an independent off switch. One combined branch perf/native-room-1227 with PERF.239 and PERF.236 per coordinator 4637637075f6.

## Decisions and evidence

User 27 Dec, “Yes, remove those ten finished checkouts”. Applies only to mume3d-perf{142,250,251,252,255,256,257,258,259,260}-1227. Retain branches and active work. Verify ancestry and archive all untracked files before removal.

## Independent review 2026-12-27 · 77ef08824678 · landcheck

- reviewer: landcheck
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 77ef08824678
- verdict: land
- check: crowd_smoke, native_fallback_smoke, bridge_deck_crowd_smoke
- measured: 264 linked samples with zero mismatches. Fresh furnished placement 10.419 to 8.311 ms, combat 6.154 to 4.993 ms. Repeat 531 to 532.5 microseconds. The user's production request supersedes the earlier opt-in trial.
- remaining: No matched startup or laptop timing. Investigate shutdown warning separately.
- source: storage/topics/crowd-native-1227/prod/landing-review-77ef.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
