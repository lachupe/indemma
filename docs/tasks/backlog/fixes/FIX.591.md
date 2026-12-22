---
id: "FIX.591"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.591 — Verifier red: graphics_settings_smoke: SCRIPT ERROR `Nonexistent 'float' constructor`, the laptop preset's render scale is no row of the picker
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

tests/graphics_settings_smoke.gd:438 (check_menu): after `dialog.picked("preset", ... "laptop")`, `float(dialog.selected("scale"))` gets null: GraphicsDialog.selected() answers null when the picker's selection is outside its values, so the laptop preset's scale 0.67 (src/runtime/render/graphics_settings.gd) is not among the scale values any more.

The verifier's search names c8c721012 (`Merge commit '4fa462e47' into docs/coordinator-todo-1119`); look at what that merge brought into graphics_settings.gd / graphics_dialog.gd.

## Acceptance

- graphics_settings_smoke green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: 9dd2849b9 (on main before this hand-over): the laptop preset's scale is 0.7, a row of RendererChoice.SCALE_CHOICES; the smoke checks every preset's scale is a row
Implemented: nothing new on fix/verifier-ui; the fix was already on main, the record had stayed open.
Validation: graphics_settings_smoke green on main 6ff034652 on arch (`tests/run_all.sh graphics_settings_smoke`: ok, 336 checks, no SCRIPT ERROR).
Next action: close with the fix/verifier-ui landing (record only)
Blockers / unverified: none
