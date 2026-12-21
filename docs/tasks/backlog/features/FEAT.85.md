---
id: "FEAT.85"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
legacy_id: "FEAT.85"
owner: "unassigned"
---

# FEAT.85 — Context and modularity follow-ups from the optimize.md review (2026-10-21)
## Goal and scope

The points of the user's untracked `optimize.md` (measured at `d103e8df9`) that the plan's
packages do not cover. Points already owned by a row of
[the optimization plan](../../../tasks/optimize/PLAN.md) are only linked; do them there.

Covered elsewhere (do not duplicate): section 1 and 4 (compact `list`, short TODO, short
AGENTS.md: D5, landed with this task); 2 and 3 (changelog cap, README split: D4); 5 (history
move, current architecture doc: D3, D6); 7 (`world_bake.py` split: B2-B4, B5-B8 remain); 8
(rendering hotspots: R2-R6); 10 (smoke tiers: T3, T4); 11 (storage and worktree noise: S1, S1b, S2).

Still open, each its own small package when picked up:

1. Expired "forwarder for one round" layers: about 29 `src` files still say it. Inventory each
   forwarder and its callers, separate permanent facades from temporary ones, repoint callers and
   tests, delete the temporary ones and lower the architecture allowances in the same landing.
   R2 and R3 delete the `MapRoomView`/`MapWindow` ones; the rest has no row yet.
2. Physical ownership matches the logical layers: new code goes directly into its layer
   directory; move an old file only when callers and `res://` paths can follow in one landing;
   shrink `tests/architecture_layers.txt` exceptions. No mass path move.
3. Two broken local links: `FEAT.24.md` and `FEAT.25.md` point at the missing `docs/inventory.md`
   (`python3 tools/project_audit.py`, `broken_markdown_links`). Retarget or drop them.
4. Active documents carry a one-line status (current contract, guide, proposal, generated index,
   evidence, history), as far as the D6 `docs/current/` set does not already.
5. Measure the savings rather than estimate them: for 5-10 comparable tasks record files read and
   bytes, searches printing over 100 lines, repeated discovery, focused versus broad tests,
   wall time and merge conflicts (PLAN row M covers one map edit only). Target: routine startup
   about 3,000-6,000 repository-context tokens.
6. Worktree hygiene: audit ownership, dirty state and unpushed commits of the registered worktrees
   (28 on 2026-10-21) before any cleanup, using the existing safe workflow; never prune from a brief.

## Acceptance

- Each item above is done or moved to its own task with the link here.
- Architecture allowance counts only decrease; no behavior change in the forwarder package.
- `python3 tools/project_audit.py` reports no broken links in current docs.

## Validation

`tools/quick_gate.sh` per package; `python3 tools/project_audit.py` for the link item.

## Decisions and evidence

- Source: `optimize.md` (untracked, the user's notes); deleted 2026-10-21 at the user's request.
- Measurements there are file-size estimates, not provider token counts.

## Handoff / resume

Updated: 2026-10-21
Commit: opt/d5
Implemented: this record only.
Validation: none needed.
Next action: pick item 1 or 3.
Blockers / unverified: none.
Proposed TODO / changelog text: none.

## Refresh 2026-12-22

Point 1 is done: tests/architecture_allowlist.json allows no forwarder any more. Points 2 to 6 were not checked.
