---
id: "P.15"
kind: "feature"
status: "superseded"
priority: "P1"
area: "performance"
legacy_id: "P.15"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5178-5201"
closed: "2026-10-29"
---

# P.15 A performance check after the 2026-10-04/05 landings

## Current triage

After-landings performance check still relevant; current P18/P19 fixes supersede much old root-cause speculation. Timings should run isolated.

Evidence: ["TODO.md:5178 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5178–5201

- **P.15 A performance check after the 2026-10-04/05 landings** (F H · U H · I H · C M) *the user, 2026-10-05: "Another
  TODO - performance check"*. Many landings in two days add work to every room or to the load: R.3 P1b (SettledLand
  stamps the settled floors into a copy of the heights at load, 146 ms), P2 (a Ground child per room view, everything
  under it), P3 (soil skirts under floor edges), the cache fix's deferred heights, Y.5 (223 more lamps with light in
  DARK rooms), Y.13 (hut props, scatter cleared under them), Y.21 (wall meshes swapped per room after its build, floor
  kinds, rugs), Y.8/Y.10/Y.11/Y.15 from 2026-10-04 (skies, side kinds, mist, falls), the Redhorn and FIX.60 re-layouts.
  Measure against the last baseline in docs/performance.md (the probe and its numbers; storage/perf/): load time, the
  frame budget and long frames walking a town (Bree, the Grey Havens), the Misty block and the Redhorn, a reach
  preload round, the instance cache's step back, node and draw counts per room. Headless first (frame_budget_smoke,
  long_frames_smoke, reach_preload_smoke, instance_cache_smoke and the probe at low load, the timings of the build
  steps); a rendered round (GPU frame times, the iGPU on the ThinkPad) only with the user's OK for that run. Then a
  bisect of what got slower and its fix, one landing at a time.
  - Found at the pause (Coordinator, 2026-10-05 evening): local_spaces_smoke (map, serial) fails on main only on
    its timing check "The rules' result is taken again, not worked out": 270.7 and 270.9 ms against 250 in two runs
    alone at load 3.4 (it passed that morning, e.g. in ae9e709f's landing). Find what made re-reading the rules'
    result from memory slower since (the HUD commits, the ranger, the lighthouses' model field: 280.6 ms on that
    branch), then fix it or move the budget with the reason. (Not looked at again; local_spaces_smoke was green in
    the full run on 22f68653 on the desktop, a faster machine.)
  - Found 2026-10-08, by bisect on the desktop (7b3c6f8f, CHANGELOG): R.3 P3's soil skirt took the main thread's
    part of a room from 5.8 to 14.2 ms; the shared readings brought the fill back from 24.7 to 17.8 ms a room
    (14.2 before P3), and a Meshy prop cost its room 20-55 ms until `data/props/imported_pieces.json` was held in
    memory (a prop's placing 7.5 ms -> 0.12). Left, as **the soil skirt's cost in a room built ahead**: the last 3-4 ms a room
    (`SoilSkirt.outline()` / `ground_across()`, `MapRoomView.foot_at()`); with them reach_preload_smoke's readiness
    goes back from 70 to 90 % (T.18). Measured on the Ryzen desktop only; the laptop's numbers were not taken.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17); P.16 decided 10-11
