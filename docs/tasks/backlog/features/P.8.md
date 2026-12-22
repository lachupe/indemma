---
id: "P.8"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.8"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4766-4810"
closed: "2026-10-29"
---

# P.8 Smaller fixes

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4766–4810

- **P.8 Smaller fixes** (F H · U L · I M · C S each):
  - **Forward+'s GPU time on the iGPU** *other machine*: on the ThinkPad's Intel iGPU it went from 34 to about 56
    ms (`archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21)`, "Reruns" and "Round 2"; 44.5 under the performance profile): 10d794d costs
    15 ms, which no single toggle explains (the shadow pass 5.2, fog 2.1, sun gain 1.4, the split sun pass 1.2), and
    d5b5b24's floor hash 7.5 ms, hashed for a third of the multiplies since (88994e6), not measured there. Next:
    round 3 on the laptop when the user is there *user* (`tools/igpu_rerun.sh --round=3`,
    `archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21)`): 10d794d's shader edits put back one group at a time, and `main-oldhash`
    against main for the hash.
  - **What the iGPU CPU report left** (2026-09-30, ThinkPad T14: the main thread about 11 ms a frame whatever the
    zoom, walking about 7 ms more). The frame rate cap, the loading panel asleep, the lights applied on change, the
    walls' fade on a glide, the lids synced after a step and the HUD's canvas landed on 2026-09-30 (CHANGELOG); none
    of it was timed on the iGPU but the HUD (about 0.3 ms there). Left: `window_rooms()` is most of the rest of a
    step (0.45-0.85 ms on the NVIDIA box, `MapLayout.near_point`); the tooltip and the surround are about 0.05 ms a
    frame each.
  - The collector's word index (2 ms at 40-60 carried items, was 52-107) and the saves of `exits.json`,
    `items.json` and `knowledge.json` on a thread of their own landed 2026-09-30; neither was timed live or in the
    running game.
  - `RoomCeiling.area_votes`' map-wide index (40 ms, once per process, in the first frames after the first-person
    toggle) could be built on the loader thread.
  - Cache `RoomLayout.known_role`'s split phrases; they are most of the 30-40 ms a crowd of 30
    costs on arrival.
  - `MapLayout.near` uses `Array.has` over up to 289 rooms, 0.25-1.4 ms per step.
  - In the whole-map view, lids still draw (`update_roofs` sets `roof.visible`, no longer every frame), and
    the prop tooltip walks the hidden room views.
  - A step through an exit to far coordinates rebuilds the whole window (264 rooms at once on the town walk). The
    window builds within its frame budget (`FrameBudget`, architecture 1.8), but the rooms are still built again:
    so are level 0's 243 rooms after a step down from a storey of the world (1.6-1.8 s at 60 frames a second),
    which could be kept as an instance left is. (check: whether the step down still builds them again, now that
    level 0's ground is kept in memory.)
  - With no shader cache at all (a new build of a shader, a new driver) the first view's programs are built in
    the first frames after the load; the asset packs' own materials (creatures, props) were never warmed.
    (check: the old figure, a 7.4 s frame off screen on the NVIDIA card and 4.7 s with the warm-up, is from before
    the switch to Forward+, which has no warm-up since 2026-09-30; its cold first sight took about 3.1 s there.)
  - The distant map's level reads each room's ground colour through `MapOverlay.resolve()`, a deep copy per room:
    most of what `MapHorizon.make_rooms()` spends (docs/performance.md, "The start, the storeys and the steps into
    a cave"). (check: whether level 0's steps 5 to 8 changed that.) `configure_side_door()` still runs in the step.
  - Set `visibility_range_end` to about 100-150 on props, rubble and vegetation. At zoom 150 the
    camera pass drew 3,557 in Bree, 1,301 of them props.
  - No shadows from low ground cover (grass, reed, stones, scree, rubble). A 2-split sun is
    optional (−6%).
  - Reuse freed rooms of the same kind (freeing costs 0.35-0.83 ms each).
  - The settled lighting is applied only on change since 2026-09-30. (check: whether `update_status()`, the
    container rings and the lamps still run every frame, about 0.1 ms.)
  - Rain and snow particles run on the CPU at 0.8-1.0 ms a frame (a deliberate choice).
  - Occlusion culling gains little, except in first person in towns and caves.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
