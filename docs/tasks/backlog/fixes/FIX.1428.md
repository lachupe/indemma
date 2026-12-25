---
id: "FIX.1428"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "model_doors.py --check exits 0 on the current store"}
topic_plan: "self"
fast_check: "tests/test_door_fit.py"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1428"]
landed: "b49f78aa0c95 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "fresh reviewer of the joint branch", "day": "2026-12-24", "sha": "fae5ed46e419", "verdict": "land", "check": ["test_door_fit.py"], "source": "storage/topics/bugfixing-1223/review-joint.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "b49f78aa0c95 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Note 2026-12-24

Built on fix/1428-model-doors-rows-1224 @ b49f78aa0c: 76 rows added, one corrected (Hollow_Oak_Trunk_Fallen_Span), a test that asks for a row per model file. model_doors.py --check exits 0. The table is a bake input whose output does not change, so it waits for the bake after 2026-12-24's: then merge main, run --check again (House kit adds rows), review, gate.

## Independent review 2026-12-24 · fae5ed46e419 · fresh reviewer of the joint branch

- reviewer: fresh reviewer of the joint branch
- day: 2026-12-24
- sha: fae5ed46e419
- verdict: land
- check: test_door_fit.py
- source: storage/topics/bugfixing-1223/review-joint.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
