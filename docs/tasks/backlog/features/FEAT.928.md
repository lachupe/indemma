---
id: "FEAT.928"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House Kit New"
verification: {"test": "tests/outside_gate_smoke.gd passes"}
topic_plan: "self"
fast_check: "tests/outside_gate_smoke.gd: no gate before the find, one gate in a cut edge after"
deep_check: "gate smokes; a live look at the outside before and after a find"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "in-progress"
branch: "feat/village-gate-when-found-1231"
worktree: "mume3d-hk-villagegate"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-villagegate", "branch": "feat/village-gate-when-found-1231", "started": "2026-12-31T15:36:14Z"}
---

# FEAT.928 — A village's outside opens a gate where a player finds a way into it
## Goal and scope

Request: the user, on the village outsides (2026-12-31): "Village has to draw all its sides itself ... It should be clear from the looking at the miniature village, where the entrances are" and "village takes care of its exits". Follows FEAT.764.
Outcome: when a player finds a way into a village, its outside opens there and shows a gate of its family, at once if in view and in later sessions. Before the find nothing differs on screen or in data, code, tests or messages.
Depends on: FEAT.764
Constraints: derived at run time from the exits and the discovery record through DiscoveryPolicy; no list of ways in the repository; no bake input; no second gate or gate before a closed fence.

Fact and owner: way.secret (src/runtime/profile/discovery_policy.gd:secret_known), read, not decided anew.

## Acceptance

- A composed outside shows no gate on a side before the way there is found, and one gate in a cut edge after.
- What stood at that way before (the side door's stone or model at the village) is not drawn beside the gate.
- Every main-thread step of the rebuild stays under 4 ms.
- Outsides whose model carries its own edge are left as they are.

## Validation

tests/outside_gate_smoke.gd (a made-up village: no gate before the find, a gate after). The rebuild on screen needs a live check.

## Decisions and evidence

Proposed by the builder: the gate piece per edge family is in data/render/outside_gates.json.

## Handoff / resume

Updated: 2026-12-31
Commit: a3ff831d3d
Implemented: OutsideGate, a keyed mesh and draft per opened sides, the stand-in of the way's own stone or model at the village.
Validation: light Python tests and text checks pass; no Godot run, so no script is compiled and the smoke has not run.
Next action: run the gate, then look at an opened outside.
Blockers / unverified: the look of the gate, the step times of the rebuild, what the side pieces draw at the cell edge on a find, warm kinds.
