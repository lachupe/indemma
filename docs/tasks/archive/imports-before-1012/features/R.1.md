---
id: "R.1"
kind: "feature"
status: "superseded"
priority: "P2"
area: "The architecture refactoring (under way)"
legacy_id: "R.1"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "135-152"
---

# R.1 Modularize mume3d

## Current triage

Architecture phases0-2 implemented, but staged big-file extraction and incremental commit costs remain; old change-CLAUDE-to-land rule already in liveCLAUDE. Do not block user map editing behind entire refactor.

Evidence: ["TODO.md:135 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 135–152

- **R.1 Modularize mume3d** (F M · U H · I H · C XL) *user, refine*. The code review of 2026-09-30
  (`archive: review-2026-09-30/report-part1.md (git tag docs-archive-2026-10-21)` §4, `report-final.md` §7) found the load pipeline hand-copied in 11
  places, a 35-file dependency cycle, 72 string lookups on `app`, ground height, colour and lighting in 3-4 copies
  (the root of the seams), and no frame budget or CI. `docs/architecture-plan.md` is plan v2, adopted by the user
  with D1-D5; its Progress table has every package. Landed: phase 0 (`tools/land.sh`, `claim.sh`, the test tiers,
  the lint, enforced since 27a5da8), phase 1 (1.1-1.13, 1.8, 1.8b) and phase 2 (level 0 kept in memory, steps 0-8).
  Open:
  - the cut-over (0.6/D4): the lint is enforced; `CLAUDE.md`'s landing rule is still to be pointed at
    `tools/land.sh` (the text is drafted; the coordinator or the user applies it);
  - 1.12c: `placed_ways()` taking the new layout, so that `relayout()` can prepare the vertical ways; the overlay
    reload's worst frame is about 635 ms, about 525 of it `LayoutPipeline.commit()` seating them on the main thread;
  - the cycle's last edge, `map_overlay` → `MapTerrain.accent_draws` (with phase 3's move of the seeded props);
  - phase 3, the big files by extraction (map_room_view, map_explorer, map_layout, map_overlay, geometry_ops);
  - world_terrain's own budget into `FrameBudget`;
  - D6 *user*: `adopt_overlay` onto the pipeline, or left as it is (plan §7);
  - "Step 7 left" and "Step 8 left" in `docs/level0-resident-design.md` (small);
  - the fold-ins from R5b: the stretch basis, the miniature root's scale and roofs on rectangles (1.19);
  - P.11's follow-ups (measured 2026-10-01: further CPU parallelism no longer waits on it).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.132 (ARCH.1-30)
