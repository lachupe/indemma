---
id: "P.13"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.13"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4916-4968"
closed: "2026-10-29"
---

# P.13 Rooms preloaded by reach

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4916–4968

- **P.13 Rooms preloaded by reach** (F M · U H · I H · C L) *user, 2026-10-01; owner: followups (archived 2026-10-02)*. The user: "I would
  try to preload and stream as much as possible in advance. Imagine spamming on the road like 20e s 20e s 20e", and:
  "The problem is, you do not know in which direction the movement goes. You have to preload a radius of rooms where
  you can land within the next X seconds." Stage 1 built 2026-10-02 (`docs/reach-preload-design.md`;
  `tests/reach_preload_smoke.gd`, `tools/reach_probe.gd`): the window keeps built, beside the rooms it draws, every
  room the body can reach by exits within X seconds of spammed moves (`Reach`: four rooms a second; doors open,
  one-way exits as they go, ways up and down and into another frame a step like any), hidden: of the frame drawn at
  rest (the pool, which now travels with a frame put away), of another frame or storey within 12 steps in the
  cache's entry for it, with what the window would draw past the three nearest gates. A step builds nothing and
  wakes what it comes to (the rooms beside the body in the step, the rest four a frame). X follows `MemoryBudget`
  (half of what the cache's low mark leaves beside the rooms drawn and the frames pinned), 3 s at least and 10 s
  at most, nothing under the low-water mark; the moves sent to MUME and not yet walked (`MoveQueue`) raise the rooms
  along their line. Off by `MUME3D_REACH=off` (which `run.sh` set for a test until stage 2). Measured off screen (40 steps at 250
  ms): rooms built in step frames 1 to 0; of what the window wants at the room arrived in, 60 % / 0 % (median /
  least) to 100 % / 53 % on the East Road into the Barrow-downs, 92 / 15 to 100 / 92 through Bree, 93 / 72 to 100 /
  100 at random; long frames 243 to 168, 195 to 108, 237 to 141. X here 10 s (1,279-1,651 rooms), 6.8 s on a
  machine of 8 GB, 4.8 s on one of 4 GB. Found on the way: `GroundCover` set the cover map as a global shader
  parameter again at every step, which made the renderer set up every material of every room built (two frames of
  60-70 ms a step with a thousand rooms kept, less and unnoticed before): set once now.
  Stage 2 built 2026-10-02 (the design's "As built (stage 2)"): a room built out of sight, and every room the window
  draws but the body's, is built in steps (`RoomPlans`): on the main thread as ever but for the bodies of its
  sides' bands and the arrays of its shaped floor (75-90 % of a room in open country: `RoomPhases`,
  `reach_probe.gd --phases`), which a worker makes from plain data and the main thread lays when made; no fact is
  read on a worker; a room built in steps is the room built at once (`tools/room_fingerprint.gd`, 862 rooms). The
  spaces' roots rest with their rooms and are built ahead (`MapWindow.resting_spaces`); an instance's surround is
  gathered ahead in slices and its mesh kept (`InstanceSurround.prepare()`); the tests run with the reach on
  (`MUME3D_REACH=off` switches it off; `MUME3D_ROOM_PLANS=off` builds every room at once). Measured: a room's part
  of the main thread 14.6 / 8.5 / 28.7 ms (mean / median / p90) to 4.7 / 4.2 / 6.4; the reach built standing
  38-41 s to 21-23 s off screen, 16 s to 12 s headless; on 20e s 20e s 20e the fill's long frames 32 to 6 off
  screen, headless 18 to none (the longest frame 107 ms to 17); no space's root built in a step's frame. Found: a
  side's band followed how many sides had been built before it (`band_steep()` appended to the list
  `NatureKit.present()` remembers): fixed, the digest counts the bands again. Left:
  1. **The fill is twice as fast, not many times**: one worker at a time makes the plans (the lane for
     godot#124010: 8-15 ms a room of open country, about 100 rooms a second), and the main thread's part is still
     4-5 ms a room, spread over cached lookups (`MapOverlay.room_props()` 0.4 ms, asked again for each neighbour;
     `TerrainFacts.relief_of()` 0.3, asked five times a room; `cell_grounds()` 0.3; the dressing settled on the
     ground 0.5). More workers need the engine's fix or the band's code proven free of untyped operators.
  2. The first step into a town or the Barrow-downs at speed with no line typed ahead: a third of its view stands
     (30 %; 14 % before); standing at the gate, all of it. The reach refills at a room a frame where it fits a
     walking frame's 6 ms.
  3. A relocation builds its one room at once in the step's frame still (`--first-step=4951`: 306 ms, 283 of it that
     room, which is 13 ms built in a window that stands there: likely the country's kit met for the first time, not
     looked into). The first room of water built in a process is one frame of 150-220 ms (`WaterFlow`'s field).
     A space's root is one piece of 3-15 ms when built ahead.
  4. `InstanceSurround` keeps what it gathered of a storey until the overlay is taken up (`key = ""`,
     `reload_visuals()`); an edit that goes through `rebuild_rooms()` alone (a room's `looks_out`) leaves a storey
     gathered before it as it was -- as a storey stood in before the edit always was.
  5. Not run: a session (`MoveQueue` against MUME's refusals), a real window, the Intel GPUs, Mobile and
     Compatibility, hours of play (the resident size), a profile with thousands of rooms known in Discovery mode,
     5,000 rooms hidden (a thousand cost nothing a frame, still or with the camera turning); the snow after the
     cover map's fix was not looked at (the tests pass).
  - **Done 2026-10-02**: stage 1 (02bd015d) and stage 2 (fce96b1f: a room built in steps, its heavy data on a worker; the Old Forest whole 9.7 -> 5.6 s; the broadleaf band look the user approved).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
