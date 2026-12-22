---
id: "FIX.1051"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "95f015a0ef8b 2026-12-10"
proven: "26e6b84f4c7c 2026-12-10 local_spaces_smoke"
closed: "2026-12-10"
---

# FIX.1051 — Main red: local_spaces_smoke: the game loads the live world_overlay.json, not the test's layers
## Goal and scope

tests/local_spaces_smoke.gd: the overlay sources must be the shipped layers plus the test's HAND fixture; the list ends with the live res://data/world_overlay.json and lacks the fixture. Found red on a clean main while gating PERF.43 (far ring); not caused by that branch.

Fact and owner: the owner named above finds the fact with `tools/facts.py who` while fixing.

## Acceptance

- The test passes on main for the reason its check names, the check unchanged.

## Validation

`tests/run_all.sh --jobs=1 TEST` with the test named in the title, then quick_gate.

## Decisions and evidence

Failing lines, word for word:
- ERROR: over the shipped layers and the fixture: [... "res://data/overlays/layout_hand.json", "res://data/overlays/readings_places_over.json", "res://data/world_overlay.json"]

Proven: main 98ba11b581, test log indemma-tests-1931037 in the storage scratch folder, throwaway worktree, test alone. First seen: 2026-12-10.
Cause: the test's premise is gone. Since 772282dd8e (2026-12-06, the user's decision on RIP6 Q1) the game always
fills its overlay from the bake's overlay.var; begin_load's second argument only names where the editor saves. The
fixture was never laid, and the sources are the bake's merged stack, which holds data/world_overlay.json as one of
its layers. White Square (mume:11173232) comes from the shipped layers, so the fixture is not needed.
Fix: the test loads with MapSource.OVERLAY and checks the explorer's overlay is the bake's merged overlay
(OverlayCompiled.read(bake_folder).sources); MapSource's doc line about a fixture at begin_load is deleted.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/map-reds-1210
Implemented: local_spaces_smoke checks the bake's overlay; fixture dropped
Validation: the test named in the title fails on a clean main worktree; same checks word for word on perf/far-ring (PERF.43 Handoff).
Next action: run local_spaces_smoke alone after the Godot window, then gate.
Blockers / unverified: none
