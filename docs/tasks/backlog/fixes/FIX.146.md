---
id: "FIX.146"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.146"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.146 — Every editor step takes ~1 s to take up, whatever the map's size
## Goal and scope

The geometry editor's take-up of a relayout costs about a second on any map, even editor_smoke's 50-room fixture,
where the layout itself is ~0.3 s. Measured 2026-10-13 (GeometryEditor.last_take_up_parts, editor_smoke, headless):
commit ~0.25 s (seat_vertical and maze), ground ~0.2-0.35 s (WorldTerrain.take_relayout), window ~0.45 s
(MapWindow.reload_visuals), plus the 150 ms coalescing wait; about 65 frames until the editor is no longer busy.
editor_smoke runs 113 such steps: ~156 s of its ~216 s. The same fixed cost is what the user waits for after every
edit in the game. Owned paths: src/runtime/editor/geometry_editor.gd take_up(), LayoutPipeline.commit(), WorldTerrain,
MapWindow.reload_visuals().

## Acceptance

- A take-up on a small map costs well under the current ~1 s (measure each part before and after).
- No change to what is drawn: layout_pipeline_smoke, ground_model_fixture_smoke, editor_smoke stay green.
- editor_smoke's wall time falls in proportion.

## Validation

editor_smoke with the TLAY timing (print last_ms, last_take_up_parts, last_layout_parts after each laid_out()),
before and after; the quick gate.

## Decisions and evidence

Found while speeding up the slow map tests (2026-10-13, the user: "optimize such tests"). Not a test-only fix:
the editor's own take-up is the cost.

### Where the ~1 s went (measured 2026-10-14, editor_smoke, headless, 113 steps, medians)

The overlay the game's editor holds is the whole shipped stack: ~16,500 rooms in `data` and in `base`. Five
whole-overlay passes per step copied or compared all of it, whatever the step moved:

| part | before | what it was |
|---|---|---|
| commit | 391 ms | `Storeys.rebind_prepared()`'s deep compares of the worker snapshot's `data` and `base` |
| ground | 376 ms | `GroundDiff.changed_level0()`'s whole-rooms compare and `MapHorizon`'s own `GroundDiff.overlay_snapshot()` copy |
| window | 725 ms | `MapWindow.note_built_from()`'s full `overlay.snapshot()` (~455 ms) and `relayout_frames()`'s whole-rooms compare |
| room | 25 ms | `app.room_changed()` |
| take_up | 1511 ms | |
| step (with the 150 ms coalescing wait and the worker's own snapshot) | 2491 ms | |

### What was cut

- **`MapOverlay` says what it said, cheaply.** `snapshot()` keeps the thread-safety copy of the layers' data
  (every group copied entry by entry: an entry is written into in place by the tests and by
  `OverlayKeys.repoint_frame()`) but shares `base` and the found layer, which are only ever replaced whole; it
  records `snapshot_of` and a `said` record of what the overlay said -- another dictionary per group holding the
  same entries. A write replaces an entry, which is then another object, so `said_same()` and
  `entries_same()` tell "written since" by identity, one comparison an entry. `said_snapshot()` is that record
  alone, for the compares that only ask what changed.
- **`Storeys.rebind_prepared()`** now asks `said_same()` instead of deep-comparing `data` and `base`. Ways worked
  out on the very overlay now drawn still stand while its data hashes to what the key holds, which is what
  catches a write to that overlay (tests/editor_move_layout_smoke.gd).
- **`MapWindow.note_built_from()`** keeps a `said_snapshot()`; `FrameDiff.changed_frames()` compares the groups
  with the identity fast path in `changed_keys()` and no whole-group deep compare for a changed group.
- **`GroundDiff.overlay_snapshot()`** is a per-group shallow copy, and `overlay_rooms()` compares the rooms one
  entry at a time (`changed_entries()`) instead of comparing the whole group and then walking a one-key wrapper.
- **The editor's coalescing wait** is 100 ms rather than 150 ms: a burst of coordinate changes within 100 ms
  (a drag, held spin-box arrows) is still one layout.

What is drawn is unchanged: the compares name exactly what they named before, because an entry that is the same
object says the same thing, and every write the game makes replaces the entry (`set_room_entry()`,
`set_space_entry()`, the layers read again). An entry is never written into in place -- as `resolve()`'s memo
(`is_same(kept[2], room_patch)`) already reads it.

### After (same machine, same hours, medians)

| part | before | after |
|---|---|---|
| commit | 391 ms | 44 ms |
| ground | 376 ms | 75 ms |
| window | 725 ms | 160 ms |
| room | 25 ms | 24 ms |
| take_up | 1511 ms | 297 ms |
| step | 2491 ms | 1127 ms |

editor_smoke's wall time on this machine: 392 s -> 244 s, both runs green with 534 checks. Not in the take-up's
parts but in the step: the worker's own snapshot is ~160 ms rather than ~455 ms (`base` shared), and the
coalescing wait is 100 ms rather than 150 ms.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Branch opencode/fix-146 (worktree mume3d-fix146). Needs verification: the user edits a room in the game and
feels the step (the acceptance this fix is for). Broad tiers after the quick gate: instance_cache_smoke (adra.xml)
runs past test_support's 870 s watchdog on this machine with and without this branch (48 checks either way) --
not a regression here.
Blockers / none.


## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
