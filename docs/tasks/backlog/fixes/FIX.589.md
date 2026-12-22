---
id: "FIX.589"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.589 — Verifier red: Meshy furniture of models-1119 off the body's size (dwarven bench 1.99 long, bed, table, chair)
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

door_leaf_kits_smoke: `The table in room 3 is 0.62 high: 0.746`, `The chair in room 3 is 0.70 high: 0.900`, `The bench in room 4 is at most 1.2 long: 1.990`, `The dwarven bed is the bed at 0.735`; meshy_looks_smoke: `a dwarf's bench is 1.2 long: (1.99, 0.50, 0.49)`, `a dwarf's bed 1.47 long: (1.52, 1.23, 2.00)`.

Landing guess: 2dc260549 / cea1711a6 `Models: install ten Meshy models (models-1119)` (data/props/meshy_kits/models-1119.json, piece dwarven_bench and others): the new models are not scaled to the kit's sizes.

## Acceptance

- meshy_looks_smoke and door_leaf_kits_smoke's furniture checks green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

2026-11-21 (FIX.587): door_leaf_kits_smoke also holds a stale check this fix removes: `check(own.pair == kit.begins_with("elven"),
"%s: a pair for the elven arch, one leaf for the dwarven doorway" % kit)` (the Numenorean kits hang their own pair since 5e6b701fe).
FIX.587 could not remove it: the gate runs every test file a branch touches, and this smoke stays red on the furniture until this
fix. Delete that line here, with the furniture fix.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: branch fix/verifier-sizes (see the hand-over sha)
Implemented: the cause was the installer's `assign` for models-1119 (data/props/meshy_kits/models-1119.json), which wrote a Man's sizes
into each dwarven appearance's `of` (bench width 2.0 / tallest 0.5, bed width 2.0, table height 0.75, chair height 0.9, chest height
0.55); MapProps.place() merges the `of` over the appearance, so the dwarven models stood at a Man's size instead of the appearance's own
(0.735 of a Man's: table 0.62, chair 0.7, bench 1.2 long, bed 1.47 long, chest 0.55). Removed those keys from the catalogue's `assign`
and from rules.json (the `widest` limits stay; they do not bind at a dwarf's size). Source guard: tools/meshy_kit/install.py refuses an
appearance `of` that sets a size the appearance sets itself (height, width, tallest), so a reinstall cannot write it back.
Tests: door_leaf_kits_smoke's "the dwarven bed is the bed at 0.735" compared the two beds' HEIGHTS, true only while the dwarven bed was
the Man's model scaled; it now compares their lengths (the size the kind sets). The stale Numenorean "a pair for the elven arch" line
is deleted as FIX.587 asked.
Validation: door_leaf_kits_smoke and meshy_looks_smoke green on arch (tests/run_all.sh --no-cache door_leaf_kits_smoke meshy_looks_smoke).
Decided by Fable, 2026-11-22 (the user may overturn): the dwarven models stand at the dwarven appearance's sizes (the decisions page:
"Dwarven furniture fits dwarves"), not at the human sizes the models were prompted at; the bench is 1.2 long and so 0.30 high.
Bake: rules.json is a bake code input (stale.py: census, edges, ledges, settle); land.sh's probe decides. The props layer
(data/overlays/props.json.gz) is stale by rules.json (test_props_layer_fresh red on the branch): the landing bakes it (land_package.sh 5b).
Next action: land; MAPEDIT.1098 (elven bed 0.5 m) is the elven appearance, untouched here: check that room after landing.

## Map edits of this class (intake 2026-11-20, linked 2026-11-21)

MAPEDIT.1098: furniture off size (elven bed 0.5 m). Fixing the class should close them; check each room when this lands.
