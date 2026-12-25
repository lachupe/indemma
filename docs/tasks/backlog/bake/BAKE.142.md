---
id: "BAKE.142"
kind: "bake"
status: "done"
priority: "P2"
area: "fix"
renamed_from: ["FIX.1139"]
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.142 — land_cells/side_banks live twice on the world surface (cells/banks aliases)
## Goal and scope

Bake reshaping, 2026-12-14: "land_cells/side_banks duplicated in land_surface.land".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- One attribute per fact (`land_cells`, `side_banks`); the `cells`/`banks` aliases and their `getattr` defaults are gone, callers moved.
- A missing land_cells/side_banks piece refuses instead of reading as None.

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

Named checks: a new test: test_land_surface_one_attribute.py (to be written by the fix: land_cells and side_banks live once on the land surface, with no cells or banks alias, and a missing piece refuses).

## Decisions and evidence

- bake/layout_py/world_surface.py:362-363 copies `self.cells = getattr(land, "land_cells", None)` and `self.banks = getattr(land, "side_banks", None)` off `land`.
- :378 also sets `self.land_cells` / `self.side_banks` on the surface, loaded by `load_land_cells` / `load_side_banks` (:450-451, :775-782).
- One producer each (bake/edge_land/land_cells_step.py, bake/edge_land/side_banks.py), but two names per fact on one object; the `getattr(..., None)` copies hide a missing value.

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more

## Refresh 2026-12-22

Landed 2026-12-14: 1db1528e86, 30862e3fa3, merge 3ab8651f44. `bake/` holds no `getattr(land, "...")` any more. The handoff above ("nothing yet") is older than the landing. Reviewed before landing (the record did not say so): HOLD, answered in 30862e3fa3, no second verdict (<storage>/bake-split/neon/REVIEW-1139-1140-codex.md). Open: the named check (tests/test_land_layout.py).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
