---
id: "FIX.1428"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "model_doors.py --check exits 0 on the current store"}
topic_plan: "self"
fast_check: "tests/test_door_fit.py"
deep_check: "landing gate"
---

# FIX.1428 — data/model_doors.json lacks rows for installed models: model_doors.py --check fails
## Goal and scope

Request: a side find of FEAT.718 (tools sweep, 2026-12-22), not a user request.
Outcome: `data/model_doors.json` holds what the installed models measure, and the cause of the missing rows is known.

Fact and owner: `model.face_leaf`, `tools/model_doors.py`

## Acceptance

- `python3 tools/model_doors.py --check` exits 0 on a checkout with the current store.

## Validation

`python3 tools/model_doors.py --check`; `tests/test_door_fit.py`

## Decisions and evidence

- The check fails. The lines seen say `table None` for installed prop models, among them pieces of meshy-visuals-b1,
  meshy-visuals-b2, meshy-ruins-props and meshy-tree-platform.
- The tool before FEAT.718 measures the same table byte for byte, so that change did not cause it.
- Open: whether props without doorways belong in the table, or the check should not ask for them; and whether the table is a bake input.

## Handoff / resume

Updated: 2026-12-22
Implemented: nothing
Next action: refine, then fix
Blockers / unverified: none
