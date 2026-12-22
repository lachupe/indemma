---
id: "FIX.488"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.488 — Every room step stalls ~1 s in SideDraw.follow_discovery (rebuilds all built side tiles)
## Goal and scope

Remove the full sweep of every built SideDraw tile when transient sight changes on a room step. Recheck only tiles
whose pieces touch rooms whose drawn state changed, preserve the full-recompute result, and avoid any sight work while
Discovery mode is off. Also narrow the separate miniature/storey body update so it does not scan every built record.

## Acceptance

- Repeated steps between rooms 3856 and 116181 spend well under 16 ms in `SideDraw.follow_discovery()` on the shipped
  map, reported by a headless warning-only probe with before/after evidence.
- Incremental discovery produces the same shown record set as rebuilding the same tiles from scratch, including a
  same-count swap, and leaves tiles unrelated to changed rooms intact.
- A sight revision while Discovery mode is off rechecks no SideDraw tile; miniature/storey visibility still follows
  the body independently of Discovery mode.

## Validation

`side_draw_smoke`; `tools/side_draw_step_probe.gd` on the shipped map; plain `tools/quick_gate.sh`; then
`tools/handover_check.sh`. No preview bake.

## Decisions and evidence

`SideDraw.follow_discovery()` follows the combined map+sight revision and currently clears the edge-light cache, then
calls `shown_count()` over every record in every built tile. `DiscoveryPolicy.look()` raises `sight_revision` whenever
its transient `seen` set changes, normally on a step. `follow_body()` is a different all-built-record sweep, but its key
changes only when entering/leaving a miniature or changing its storey, not on ordinary world steps.

The isolated shipped-map probe gives SideDraw 1,923 already-built world tiles and alternates 3856/116181 ten times:
before, mean 150.272 ms and max 151.365 ms; after the room-to-tiles index, mean 0.014 ms and max 0.015 ms. The timing is
reported evidence, not a hard test.

## Handoff / resume

Updated: 2026-11-13 Europe/Berlin
Commit: implementation `42b4e37ff1fb6cfe0c42b5ea2baf37c9162c12c7` on `perf/side-draw-step`; this handoff record is the following
docs-only commit
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: indexed piece tiles by bordering room once; discovery diffs map changes plus old/new transient sight sets
and rebuilds only indexed built tiles; Discovery-off sight changes are stamp-only; body/storey changes use the same
index; shown record identity replaces the count-only cache.
Validation: `side_draw_smoke` PASS (551 checks); shipped-map step probe 150.272 -> 0.014 ms mean, 151.365 -> 0.015 ms
max over 10 steps and 1,923 built world tiles; plain `tools/quick_gate.sh` PASS on the implementation (4/4 Godot,
53/53 Python, 110 s). Final-tip gate and handover check follow this record-only commit before push.
Next action: assign the provisional FIX id, then land `perf/side-draw-step` through the integrator.
Blockers / unverified: provisional FIX id must be assigned before landing because the sandbox cannot write the shared
ticket ref; no preview bake or non-headless run was performed, as required.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: SideDraw.follow_discovery uses _tiles_by_room index (side_draw.gd:345); probe 150 ms to 0.014 ms.
