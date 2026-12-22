---
id: "Y.1"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.1"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5463-5498"
closed: "2026-10-29"
---

# Y.1 Heights, first step

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5463–5498

- **Y.1 Heights, first step** (score 5.0; C S; I highest): a `reading` source in tools/terrain_facts.py (soft facts
  weighted by basis, archive: readings-proposals/heights.md (git tag docs-archive-2026-10-21)), measured against Pandora on the misty block, nothing drawn;
  the big-mismatch list as a hand-work queue. Owner files: terrain_facts.py (performance session's: claim first).
  Open questions: which area is first without Pandora, the Trollshaws or Bree's surroundings; rivers a bank's drop
  below their banks (D2)?
  State 2026-10-03: built, switched on nowhere (an area takes it with `"readings": "soft"`); the bake ranks it 5,
  under Pandora, and skips held facts; the shipped bake is byte-identical. Measured in
  archive: readings-proposals/heights-measure.md (git tag docs-archive-2026-10-21): on the misty block's relief, 69% of the soft rises agree, 7% conflict,
  89% of the stated ways go the land's way; Pandora draws 97% of the block level and cannot calibrate. After the
  user's correction (order near-hard, amount soft) each rise has a hard `order` bound and a long-range tier is held
  apart: the land breaks 12% of the hard exit orders, 16% of the quoted long-range ones. Queue of 242 rows (95 in
  the block) in heights-queue.md, for a person. Next: the area entry without Pandora (`"pandora": false`)
  once the user picks the area; relief_read's intake (heights.md section 2) is what would move the misty block.
  **The user, 2026-10-04:** "Turn them on everywhere": the readings' height hints (a soft source, orders kept, amounts
  soft; memory mume3d-readings-height-soft-hint) go on map-wide, not area by area. Map soil's (the relief and the bake),
  after its R.3 chain.
  - The bake's three faults (heights-everywhere REPORT, "What the bake needs" 1-3), 2026-10-10, branch
    bake-three-faults, scratch-tested, NOT landed, one commit each: 1 seeds (babc7c07) changes main's land round
    the Redhorn (2,263 texels, no room); 2 rivers (0758e201) lets 22 Redhorn rooms down (Mirrormere 8.0), rivers over
    a bank 20 -> 9 on main, 101 -> 7 with the 39 areas; 3 seams (47a459a2) joins touching areas of the same settings
    into one solve (the list's order then moves nothing; main unchanged), but its exact pass then carries the
    Redhorn's and the Misty block's step cones across the joint region (Eregion's plains up to +40).
    Open questions: land 1 (the Redhorn's land without the Misty block's fins)? Recommended: yes. Land 2 (the
    Redhorn's rivers let down, Mirrormere 8.0 lower)? Recommended: yes. Fix 3: keep it for "everywhere" only after
    the cones are handled, or go to the report's map-wide solve? Recommended: hold 3, decide with Y.1's design.
    **Answered (the user, 2026-10-10):** fix 1 yes, fix 2 yes, fix 3 dropped (kept reverted, 27ab3592 on
    y1-first-solve, so it can come back from 47a459a2).
  - **Package 6a, option A built and measured (2026-10-10, branch y1-first-solve, shipped off):** the readings in the
Bake faults answered 2026-10-10 (the user): fix 1 yes, fix 2 yes, fix 3 dropped (kept reverted, 27ab3592 on y1-first-solve, can come back from 47a459a2); package 6a measured (branch y1-first-solve: W 0.5, anchor 0.1, cap 2.3); history in docs/history/todo-done-2026-10.md
    Open questions: count the orders between two water rooms as the water's (dry land alone: 351 of 4,582 broken,
    7.7%, passes) and bake with mode soft? Recommended: yes, after a look at the Trollshaws and the ABR mgoto places.
  - **Baked 2026-10-10 (package 6, branch p6-the-bake; CHANGELOG "The one bake of 'Wire what's read'"):** mode soft, W 0.5, anchor 0.1, cap 2.3 in
    bake.json; data/world/reading_facts.json in .gitignore, made again before each bake (`tools/terrain_facts.py
    --readings-everywhere --map=...`; the bake stops without it). The land is the measured R cap 2.3 byte for byte;
    12,281 rooms moved by the readings, median 0.29, p90 1.16, 382 at the cap; 380 orders broken at the end. The base
    land of the Misty block's sequence is baked with `--readings off`. Not looked at in the game.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
