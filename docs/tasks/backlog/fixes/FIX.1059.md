---
id: "FIX.1059"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "cc0092f9cd0d 2026-12-12"
closed: "2026-12-16"
---

# FIX.1059 — One owner of 'this cell touches the true sea': the sea mask's three cell reductions beside land.cell's sea
## Goal and scope

Four bake sites answered "is this cell sea". The first is `land.cell` in `bake/edge_land/land_cells.py` (FEAT.586).
It counts sea and lakes by applying `READ_SEA` to the mean blue of the cell's `classes.bin` texels.
Three readers used their own reductions of the true sea mask from `bake/land/sea.py`.

- `tools/side_kinds.py` accepted any sea mask texel in the cell at or above 128.
- `bake/planes/planes_faces.py` sampled the mask at the drawn room's centre.
- `bake/side_pieces/frame_land.py` sampled the middle texel of each queried map cell.

Give the sea mask reduction one owner. Fable's review of FEAT.586 slices 2a+2b, F9, found that the three readers run
inside or before the stage that writes `land_cells.bin`.

**Fact and owner.** `land.sea_cell` is owned by `bake/shared/sea_cells.py:touches_sea`. `land.cell` owns the blue cut.

## Acceptance

- The three sea mask readers use the registered `land.sea_cell` rule. The `land.cell` rule remains separately registered.
- A trial bake lists output changes and verifies that they follow the changed cell answers.

## Validation

Run `tests/test_sea_cells.py` and `tests/test_fact_owners.py` one file at a time. The user is running the Godot smokes
and the plain quick gate. The bake comparison is pending.

## Decisions and evidence

See F9 in the FEAT.586 review at `<storage>/bake-model/switch/FABLE-REVIEW-EDGE-LAND.md`.

Use any true sea texel within the whole cell. A coastal strip can reach a cell without covering its centre.

- Side kinds use the water room's map cell at a closed side. A strip of ocean in that cell is enough evidence for the
  shore.
- The planes join protects existing room-to-reach assignments at the sea. Use contact anywhere in the cell containing
  the drawn room's centre, the same coordinate basis the tile uses for deciding which room it paints. The preceding
  check that the tile paints the room still applies. An absent mask supplies the all-dry fallback.
- Frame fronts look for contact in the front room's map cell and the cells in front of it. One sea texel suffices to
  keep a seaward front. Frame water kinds use the world room's map cell because the frame opens onto its water body.
  Point sampling still controls the actual shoreline so a sea front can keep its dry land.

The shared read uses the mask's existing 128 cut. The mask is written with values 0 and 255, so it decodes the same
texels as the planes and frames did before. Cell bounds use the classes raster resolution and require the complete
cell to be inside the mask. That preserves the side-kind bound check and prevents an off-map point from truncating
into the first cell.

## Handoff / resume

- Updated 2026-12-11 on `fix/1059-codex`. Git could not lock the worktree index because it is read-only, so the changes
  remain uncommitted. The final commit needs these trailers in order, `Fixes: FIX.1059` and
  `Co-Authored-By: Codex <noreply@openai.com>`.
- `sea_cells.touches_sea` owns `land.sea_cell`. Side kinds, the planes reach join, and frame fronts and water kinds
  all call it. The registry guards against the old mask reads and centre-texel reductions.
- Passed seven synthetic sea tests, 28 fact-owner tests, seven bake-folder tests, and 58 frame-land tests. The facts
  registry and task-index checks passed.
- Pending verification includes the user's Godot smokes and gate, and the trial bake comparison.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
