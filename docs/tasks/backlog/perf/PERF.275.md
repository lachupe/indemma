---
id: "PERF.275"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Record coverage and costs, compare all face streams with live output"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare captured rows and changed input fallback"
deep_check: "Measure room tile size, incremental bake, startup and first walk from identical data"
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/rock-1227"
worktree: "mume3d-rock-1227"
stage_note: "Sharing room face generation with 8t after release."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-rock-1227", "branch": "perf/rock-1227", "started": "2026-12-27T17:04:24Z"}
---

# PERF.275 — Bake static room rock faces and validate geometry at attachment
## Goal and scope

User, 27 December 2026. “Go on with prebaking the rock faces as well, align with the bake session. What else can we move from startup to bake?”

Share one geometry producer between room tiles and runtime. Reuse unchanged rows without launching the whole-world faces batch. Keep visibility, discoveries, materials and attachment live. Separate from held BAKE.207 wall facts and PERF.142 Adaptive landscape. Follow the bake rules, folder split and ADR 0212. New fact room-rock-geometry owned by FaceGeometry.

## Acceptance

- Room tiles hold validated static rows. No speculative secret variants.
- Compare every field against live generation. Missing, changed and unsupported cases still draw correctly, including old packs and split rooms.
- Measure incremental bake time, archive size, hits, misses, memory, settled time and walking cost against control.

## Validation

Run folder split, room_tiles_smoke, face_rows_smoke and fill_facts_wait_smoke, then matched comparison after release freeze and review.

## Decisions and evidence

The late draw stall remains unattributed. See storage/topics/crowd-native-1227/prod/rockdeps.md, late-stall.md and startup_rank.md. Asked Bake on the board about 8t, message 0d0cb7faa48e.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: perf/rock-1227 from 5a9dda32f5
Implemented: in progress
Validation: pending
Next action: integrate and review
Blockers / unverified: Arch frozen for release

## Integration and independent review, 27 December

Local perf/rock-1227 at 5fe88a5b1d. Step 8t existing ground payload and compressed validated FaceRows. 8t, 8tp, 8te and downstream verification/export wake. Check 8u stamps, unchanged floor pictures, props, trees, ground batches and asks. Eligible ground records and room tiles change. Historical nb1225 8t took 327 s. Added time and size unknown. Compare kept versus cold including neighbour, height and secret changes. Independent static review held 2078be1e88, see storage/topics/crowd-native-1227/prod/reviewrock.md. Follow-up fixes address cleared test sink, actual drawn hit comparisons, unreachable rows, secret vertical joins, layer and forwarding rules. Static diff passes. Arch freeze prevents compile, tests, bake or comparison. Include architecture, folder split, scripts compile, way kit and both tile generations. Await Bake response on integration before release handover.
