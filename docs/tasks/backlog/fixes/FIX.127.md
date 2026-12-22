---
id: "FIX.127"
kind: "fix"
status: "done"
priority: "P1"
area: "assets"
legacy_id: "FIX.127"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6048-6050"
closed: "2026-10-12"
---

# FIX.127 way_kit_smoke red on main

## Current triage

Fixed 2026-10-12 (d0bba858, 3ac6bb5a, c9551126, 59872723): a kit-sided way takes a doorway in the kit's rock; a door its exit names hangs in it as `WayDoor_<dir>_<side>` through the side's own leaf choice (RoomDoors.hang_arch_leaf()) and swings by the way's direction. way_kit_smoke green with adra.xml (quick gate 7/7). Every kit hangs a leaf, the elven kits their own pair since 2026-10-08, so a way door swings in each (way_kit_smoke holds it). Left: the open leaf has not been seen in a render.

Way kit expected timber opening absent; check whether current facing-way design supersedes expectation before changing golden.

Evidence: ["TODO.md:6048 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6048–6050

- **FIX.127 way_kit_smoke red on main** (found 2026-10-10 by the models session, on 80bba685 alone): "109552 up to
  109553 (north) / 109560 up to 109557 (north): both rooms stand way_timber in the wall: nothing, nothing". Owner: none
  yet.
