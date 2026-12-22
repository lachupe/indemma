---
id: "FIX.416"
kind: "fix"
status: "done"
priority: "P2"
area: "tools/tests"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.416 — Quick gate: 33 python tests read files by path with no guard line, so a change never picks them
## Goal and scope

tools/pick_tests.py picks a python test for the quick gate by what it imports or names, or by a `# guards:` line. A test that
walks files by glob (glob, rglob, os.walk, git ls-files) imports none of them, so a change to those files never picks it, and
it first runs on main. This bit three times on 2026-11-09: the bake reach (fa88a14b1), the size check (FIX.414's pre-landing)
and the tier check (dfdbf23f9). Those three and the folder split got guard lines (9518d00b7, fix/tiers-guard). These still
read by path with no guard line (a grep, so some may be false hits: check each):

  - `tests/test_bake_knobs.py`
  - `tests/test_bake_layering.py`
  - `tests/test_bake_script_paths.py`
  - `tests/test_bake_scripts.py`
  - `tests/test_bake_spaces.py`
  - `tests/test_blender_kit.py`
  - `tests/test_export_filters.py`
  - `tests/test_face_kinds.py`
  - `tests/test_finds_pull.py`
  - `tests/test_gate_syntax.py`
  - `tests/test_hand_layers.py`
  - `tests/test_kit_trees.py`
  - `tests/test_land_codecs.py`
  - `tests/test_ledge_rule_owner.py`
  - `tests/test_mapedit_inbox.py`
  - `tests/test_mapxml.py`
  - `tests/test_marsh.py`
  - `tests/test_no_client_closing.py`
  - `tests/test_one_canopy_rule.py`
  - `tests/test_project_audit.py`
  - `tests/test_quick_gate.py`
  - `tests/test_rim_easing_owner.py`
  - `tests/test_shared_helpers.py`
  - `tests/test_side_kinds.py`
  - `tests/test_side_record.py`
  - `tests/test_smokes_end_test.py`
  - `tests/test_task_index.py`
  - `tests/test_texture_imports.py`
  - `tests/test_tools_conventions.py`
  - `tests/test_tools_reach_bake.py`
  - `tests/test_user_paths.py`
  - `tests/test_vocab_parity.py`
  - `tests/test_water_verdict_ratchet.py`

## Acceptance

- Each one either has a `# guards:` line naming what it walks, or is shown not to need one. A test that is outdated or a
  duplicate is removed (the user's rule).
- Better, if it can be done as one rule: tools/pick_tests.py reads a test's glob patterns itself, so no line can be forgotten.

## Validation

tests/test_pick_tests.py; quick_gate.

## Decisions and evidence

Found 2026-11-09 by the follow-up session while fixing the tier guard.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: see branch fix/416-picker-globs
Implemented: tools/pick_walks.py reads each python module's own walks from its AST (Path.glob/rglob, glob.glob, os.walk,
os.listdir, iterdir, `git ls-files` pathspecs; roots from assignments, parameter defaults, loops over constant tuples);
PythonGraph.reaches() picks a test for a changed file matching a walk of the module or of a file it imports or runs
directly ("walks: GLOB (via FILE)"); `pick_tests.py --unresolved` lists the walks it cannot resolve. 27 of the 33 walk the
repository and now resolve; finds_pull, gate_syntax, mapedit_inbox, quick_gate and task_index only walk temporary trees
(nothing to pick); project_audit lists the whole tree with `git ls-files` and got a guard line. Hand-written guard lines
that the reach or the walks now cover were removed; nine files keep one, each with a comment saying why.
Validation: tests/test_pick_walks.py, tests/test_pick_tests.py, tools/quick_gate.sh, tools/handover_check.sh.
Next action: land.
Blockers / unverified: none
