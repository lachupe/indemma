---
id: "PERF.117"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Cold tiles resolve variants on the first worker pass and keep the same transforms on return"}
topic_plan: "docs/plan/room-build-track.md"
fast_check: "Side tile worker fixture covers cold and warm dispatch, change invalidation and immutable snapshots"
deep_check: "Compare actual Bree tiles and walk on the edit machine with the same pack"
implementers: ["01a27600-f831-7392-80c3-94078c569be0"]
stage: "gate"
branch: "perf/117-side-facts"
assignment: {"session": "01a27600-f831-7392-80c3-94078c569be0", "machine": "archalpha", "started": "2026-12-15T22:51:02Z"}
---

# PERF.117 — Prepare nearby terrain incrementally and share immutable side tile inputs

## Goal and scope

The user on 2026-12-15 said “Ok, go as you planned, update the track first.”
See the [approved order](../../../plan/room-build-track.md#runtime-streaming). Keep terrain preparation and side tile dispatch within the frame allowance. WorldTerrain and SideDraw keep their respective drawing decisions. Bake reshaping owns the static inputs.

## Acceptance

- Yield between terrain pieces. Keep old data valid during changes and reject stale work.
- Give side workers stable inputs without repeated deep copies per tile. Preserve discovery and changes to the ground, models and distance settings.
- A cold side tile can request the actual mesh on its first worker pass. Once those facts arrive the next pass completes. An unchanged, warm tile completes in one pass.
- Keep ADR 0364 command and text priority and the existing bake contract.

## Validation

Exercise terrain movement, side changes, worker isolation and zero allowance. Compare arrival and walking with the same world. Run the quick gate. Verify Bree at local:117089 and on entry by walking.

## Decisions and evidence

The two earlier Bree arrival frames spent 545 and 531 ms in terrain follow. This includes several operations. Time them separately before choosing native kernels. See `<storage>/perf/bree-arch-1215/RESULTS.md`.

## Handoff / resume

On 2026-12-15 the nearby mask now yields between rooms, cells and eight-row comparisons.
Only complete patches publish. Changing the horizon discards obsolete work. Distant
relocations compare the two windows individually. Side tiles reuse read-only input
snapshots and the frame index. See detail_changed_smoke and side_draw_smoke.
The land.owned, land.base and land.upload scopes distinguish remaining synchronous
costs. Arrival timing, rendered parity and sustained movement remain to be measured.

## Current work 2026-12-15

Terrain preparation merged in `36ab3d552e`. Verify visible parity, sustained motion and timing on the Bree arrival and return with Performance.

## Wall tile invalidation, 2026-12-15

The user saw walls arrive about a minute late on the laptop at the Prancing Pony. The headless
world check at the sign found four side tiles touching the five rooms. Three required two more
worker passes to fill missing mesh facts before attaching their kit walls. See
storage/perf/ppi-1215/ppi-f.log. The separate issue of which walls should be visible is FIX.1174.

Every model replacement used to invalidate the entire side queue, including unrelated requests
still waiting for their first result. Each tile now has its own queue owner and revision. A model
arrival, local discovery change or storey change invalidates affected pending results as well as
built tiles. A complete discovery reset or map clear still invalidates all outstanding results.
The two-tile regression failed before the change and passed afterwards, including rejection of
obsolete work during refresh and clear. The measured laptop delay has not been reproduced.

## Cold side tiles and queue timing, 2026-12-15

The user wants the worker diagnosis and streaming improvements in parallel. Defer the
transport rewrite. Text presentation still depends on drawing. The offline worker stack
probe and the two normal Play launches with shared caches are separate from this change.

SideDraw resolves installed variants when gathering visible records. A shared, immutable
snapshot covers only the encountered kinds. A new table or changed model choices discard
the snapshot and outstanding jobs. The worker still picks the actual variant and requests
only its required mesh facts. Keep model trials and local changes working before a bake.

The synthetic cold tile took three deliveries before this change. A cold tile now needs
at most two and a warm tile needs one. In the headless Bree check, the four tiles beside
the Pony took 10 pose passes before and 7 after. All four serialized pose hashes and all
five visibility observations matched. Evidence in `<storage>/perf/side-facts-1215/`.
Check the release trace for time without a turn and time to drain. Neither metric proves
the final models were visible. Real-device presentation timing remains open.
