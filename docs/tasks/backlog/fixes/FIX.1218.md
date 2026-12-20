---
id: "FIX.1218"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Stabilize lead (agy-ca702afd)"
verification: {"visual": "Troll doorway model is ~1.4m deep with centred origin so door leaf seats in its throat"}
topic_plan: "self"
fast_check: "Focused troll doorway depth/seat test"
deep_check: "quick_gate --landing + visual check"
implementers: ["Stabilize lead (agy-ca702afd)", "agy-ca702afd"]
stage: "handed-over"
branch: "fix/1218-troll-doorway-depth-1219@f076c32f26"
worktree: "mume3d-fix1218"
stage_note: "rebased onto origin/main d00fcdb9de, quick_gate --landing PASS, fresh review PASS; queued for 13:00 bake"
assignment: {"session": "agy-ca702afd", "name": "Stabilize lead (agy-ca702afd)", "machine": "archalpha", "worktree": "mume3d-fix1218", "branch": "fix/1218-troll-doorway-depth-1219@f076c32f26", "started": "2026-12-20T09:56:36Z"}
---

# FIX.1218 — The troll doorway model is 2.76 deep with its origin on its back face, so no leaf can be seated in its throat (its brief: 1.4 m deep)
## Goal and scope

Request: found by FIX.794's leaf-in-doorway slice (2026-12-17). The user's words for the class (Kizdin Crafts, request f9346ea3): "the doors are not in the doorway, but standing a bit outside of it".
Outcome: `assets/wallkits/troll/gate.glb` (module:troll-doorway-slabs, job ks2-012) is laid by its origin on the side line like every other doorway piece, so its passage straddles the side line. Today the model spans z -2.76..0 (its origin on its back face) against its brief's "4.4 m wide and 4.4 m tall and 1.4 m deep ... flat back", so its throat (-2.68..-0.38) does not cross the side line and a leaf hung at ±depth/2 stands out of it on one face. Refit the model (skill indemma-fix-models: centre and depth only), then rerun `tools/doorway_openings.py`.
Depends on: none
Constraints: indemma-fix-models (allowed edits only); the doorway opening's one measurer stays `tools/doorway_openings.py` (FIX.922, FIX.794).

Fact and owner: the doorway's opening (`data/doorway_openings.json`, written only by `tools/doorway_openings.py`).

## Acceptance

- The troll doorway model's depth is its brief's 1.4 m within a tenth and its passage straddles its origin; `tools/doorway_openings.py` gives it a throat depth below its whole depth.
- `tests/test_door_fit.py` Table: the troll gate leaves `UNSEATED` and the leaf test holds on it.

Capture rooms: 8567

## Validation

`python3 -m unittest tests.test_door_fit.Table`; a picture of one troll doorway with its leaf shut, from both rooms.

Named checks: tests/test_door_fit.py Table asserts that the troll gate leaves UNSEATED and its leaf test holds, with the doorway depth within a tenth of 1.4 m.

## Decisions and evidence

- Measured 2026-12-17 (rays across the opening at each depth, `tools/doorway_openings.py` throat()): troll gate width 1.6, bounds z -2.76..0.00, throat -2.68..-0.38.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: refit the model's depth and origin
Blockers / unverified: whether any troll doorway carries a leaf today (count in data/world/ways.json.gz before the refit)
