---
id: "FEAT.404"
kind: "feature"
status: "done"
priority: "P2"
area: "architecture"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.404 — Geometry ops leave the game: move them beside tools/geo_tool.gd; the runtime keeps only what #createticket and the props editor need
## Goal and scope

The user, 2026-11-29: "The geometry operations used offline by tools/geo_tool.gd ... This probably may be moved to
bake?" Then, on hearing that no bake step runs them and that the folder rule puts developer tools in `tools/`:
"Then it's tools, may be?"

The in-game geometry editor is gone (FEAT.364, FEAT.286), but its operations still ship inside the game:
`src/runtime/features/edit/` (GeometryOps and `ops_*.gd`, about 4,900 lines) and `src/runtime/map/relax_solver.gd`.
Only the offline `tools/geo_tool.gd` (with `tools/lib/geo_journal.gd`) drives them. `tools/` is left out of the export.

1. Give the runtime pieces that lean on the ops a small home of their own in the runtime:
   - the `Selection` type, which `#createticket` uses (`session_controller.gd:946`, `mapedit_request.gd`);
   - `DRAWN_AS`, which `drawn_place.gd` and `info_bar.gd` read;
   - what the props editor's save path uses (`overlay_editor.gd`, `overlay_document.gd`, `overlay_relayout.gd`,
     `edit_step.gd`, RelaxSolver if the props editor needs it).
2. Move the rest beside geo_tool (for example `tools/geo/`): GeometryOps, `ops_*`, and RelaxSolver if only the ops use it.
   Their tests follow them.
3. A contract test forbids `src/` from reaching `tools/`, ratchet 0. Check whether architecture_smoke already does.
4. Update `docs/current/editor-and-map-edits.md` and `architecture.md`'s layer table, and the moved paths
   (`tools/moved_paths.json`).

## Acceptance

- The export no longer holds the geometry ops.
- `tools/geo_tool.gd` runs its script commands as before. Prove it with its own smoke on a fixed script, giving the
  same overlay before and after the move.
- `#createticket` and the props editor work as before.

## Validation

The geo_tool smoke, the props editor smokes, scripts_compile_smoke, architecture_smoke, quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-29 (above): the offline geometry operations belong in `tools/`, not in the game.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Refresh 2026-12-22

Nearly done: GeometryOps and the `ops_*` files stand in tools/edit/. Left: src/runtime/map/relax_solver.gd, used only by tools/edit/ops_relax.gd, tools/geo_tool.gd and tests/relax_smoke.gd. Move it there too.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
