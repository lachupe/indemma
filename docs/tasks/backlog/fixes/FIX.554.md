---
id: "FIX.554"
kind: "fix"
status: "done"
priority: "P1"
area: "tests/side-draw"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified 2026-12-02: its smoke passes on main (UI Fixes' --no-cache triage, storage/tmp/reds-triage); test-red ticket, user to close"
proven: "272b8c6a953d 2026-12-02 side_draw_smoke"
---

# FIX.554 — side_draw_smoke red on main: 7 forest trees 'visibility range, no cone' and 2 kit:look/timber/wall:box checks
## Goal and scope

`tests/side_draw_smoke.gd` fails 9 checks on clean `origin/main` (972f7ff1c, 2026-11-18, run by the hut-walls session on a
detached worktree): 7 forest-tree checks reading "visibility range, no cone" and 2 `kit:look/timber/wall:box` checks.
fix/hut-walls-inside (MAPEDIT.971/972/974/975) landed in package m1118d with this red shared with main, on the desktop
coordinator's call. Find what made them red (a change in the filler or dial work, FEAT.294/295/303 or FIX.552, is the
first suspect for the trees; the timber wall box for the two kit checks), and either fix the drawing or remove a check that
asserts an outdated rule (AGENTS principle 2: tests guard rules, not map state).

## Acceptance

- side_draw_smoke green on main, with no check weakened beyond what an outdated rule justifies.

## Validation

side_draw_smoke by name; quick_gate.

## Decisions and evidence

- Filed by the laptop coordinator at the desktop coordinator's request, 2026-11-18 (channel post 03:54).
- Evidence: the hut-walls hand-over on the laptop channel (fix/hut-walls-inside 3165d88e8): "side_draw_smoke red on 9 checks
  (7 forest trees 'visibility range, no cone', 2 kit:look/timber/wall:box), and clean origin/main 972f7ff1c fails exactly the same 9".

## Handoff / resume

Updated: 2026-11-18
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: find the cause of the 9 checks on main
Blockers / unverified: none
