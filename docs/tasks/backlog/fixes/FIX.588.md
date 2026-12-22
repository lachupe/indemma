---
id: "FIX.588"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.588 — Verifier red: python_unittests: desolation model pictures break the import rule; the stand-in catalogue names removed portal_icon functions
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

- `test_texture_imports.Shipped.test_every_shipped_model_picture_follows_the_rule`: 20 pictures under assets/props/meshy-desolation-models (the first Barn_Collapsed_Timber_Image_0.jpg) break the rule: `tools/texture_imports.py fix`, then import.
- `test_procedural_standins.Catalogue.test_every_owner_exists`: src/runtime/rooms/portal_icon.gd has no `build_gate`, `build_kerb` (removed by 41feb546f); the catalogue still names them.
- (The third, test_project_audit's home-path ratchet, was FIX.582-586's absolute picture paths: fixed in the triage branch.)

Landing guess: the models/desolation-1119 install and 41feb546f (2026-11-19).

## Acceptance

- tools/py_tests.sh test_texture_imports test_procedural_standins green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: branch fix/verifier-ui (FIX.588 commits 16ac03541, 13095f5b9; rebased SHAs in the hand-over)
Implemented: The class at its source: `tools/store.sh push` (store_check.broken_pictures()) refuses any pack whose model pictures break the import rule, so no install path (Meshy kits, Tripo, wall kits) can ship a lossless picture again; tests/test_store_pack_push.py PicturesRule holds it. tools/meshy_kit/install.py applies texture_imports.compress_pictures() after its Godot import and imports again. The 210 pictures (not only the desolation 20: tripo creatures 42, meshy-models-1121 39, lcplants 36, ... wallkits/rough 5) fixed with `texture_imports.py fix`, imported on arch and pushed (store a18751bf; data/store.json on the branch). The stand-in catalogue drops portal_icon's build_gate (FIX.522, faaf585c1: a gate is a door in a wall now) and build_kerb (005cb1979); the ticket's guess 41feb546f was wrong.
Validation: red reproduced on main 6ff034652 (arch); green on the branch: `tools/py_tests.sh OUT test_texture_imports test_procedural_standins test_store_pack_push test_store_check` (4 modules, 0 failed).
Next action: land (no bake: tools, tests, store .import files and data/store.json only); other machines `tools/store.sh pull`.
Blockers / unverified: none

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> tests.test_procedural_standins is still red on main 16a03368e (1 of 3 failing, run 2026-11-22): test_every_owner_exists names build_viaduct in data/art/procedural_standins.json, which object_bridges.gd does not have. The picture-import half passes.

Look at: python3 -m unittest tests.test_procedural_standins

Pictures:

Pipeline 2026-12-01 (ticket cleanup): branch fix/verifier-ui gone (2026-12-01); back to the open pool.

## Closed 2026-12-11 (Track C triage)

tests.test_texture_imports (0 model pictures break the rule) and tests.test_procedural_standins (3 tests) pass on this tree, which is origin/main plus ticket records only; the standin catalogue no longer names build_viaduct. Tools-only (ADR 0222).
