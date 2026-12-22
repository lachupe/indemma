---
id: "FIX.115"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.115"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1354-1360"
closed: "2026-10-29"
---

# FIX.115 A ruled dark edge where a mountain trail's floor ends over lower land

## Current triage

Ruled dark trail/skirt edge remains a presentation fault; trace current ground/skirt rather than retain speculative diagnosis as fact.

Evidence: ["TODO.md:1354 (live snapshot 2026-10-12)"]

## Closing evidence

Closed 2026-10-29 as done, covered by FIX.268 (done; verify's straight_faces check holds natural faces between rooms off the cell line). The 15279 open-land case is FIX.121's item (5), noted there. Triage 2026-10-29 (critic-tickets D2-27).

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1354–1360

- **FIX.115 A ruled dark edge where a mountain trail's floor ends over lower land** (F L · U M · I L · C M) *the
  pictures of 2026-10-08 (captures-2026-10-08/mountains/mapedit10-15257-from-north-after.png: right of the middle, the
  east rim of 15258; mapedit11-15279-looking-east-after.png: the dark straight line under the character)*: the
  floor's edge and its soil skirt stand as a straight dark line a cell long over the land drawn below it. Nothing
  natural follows a cell's line. Likely FIX.93's kin (two eased grounds that do not meet) or the skirt's own edge;
  not traced.

## Handoff / resume

### 2026-10-15, night run (night-ground, branch `night/ground`): traced, not changed

Probe (`storage/night-2026-10-15/ground/probe_faces.gd --rooms=15258,15263,15252,15279`, today's main): The Redhorn
Pass 15258 (floor 109.69) and 15263 east of it (112.88) are both MOUNTAINS, 3.19 apart, with **no exit between them**
(15258 leads south and west, 15263 north and east). Their shared side is built with no side step at all (no face, no
lip, not joined: `side_steps` empty) and its boundary style is rock. That is the class FIX.121's round 2 counted, "the
427 sides that are neither joined nor a face": neither ground eases towards the other and nothing stands on the line,
so the step is straight on the cell's line, closed by the soil skirt. The second picture's line (15279, Mountain
Trail, east side towards nobody, `lip: true` on its north side) is the same rule's edge towards the land.

Where a fix lies: the meeting of two world rooms' grounds where no way joins them is the ground model's
(`src/ground/`, `MapElevation.continuous()`/`face_step()` in src/world/map_elevation.gd:419-428 decide joined vs face;
the shipped ground is baked). mume-da is working on FIX.178 (rock-side gaps, terrain_smoke) in src/ground tonight,
so this was not touched. Proposed: let two natural rooms with no way between and a step under the face height lean
towards each other across the side (each to a midline that wanders, as `GroundEdges.cliff_side()` does for tall
falls), or stand a low wandering crag there. That is FIX.121's item (5) and wants the user's view of the round-2
pictures first. Kept open.

### 2026-10-24, FIX.268 (branch fix/cliff-lines)

The planes stage's natural faces now stand on one wandering line (bake/face_line.py) instead of the cell line; --verify fails on a
natural face between rooms running a cell's side on its line (87 on main, 0 on the branch). See FIX.268 for what it leaves (faces toward
open land: this record's item 3; faces at water).

**2026-10-24 audit:** covered by FIX.268 (branch fix/cliff-lines, landing now).
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; FIX.268 covers it (D2-27, critic upheld); 15279 east side goes to FIX.121 item (5)
