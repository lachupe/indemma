---
id: "FIX.2549"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-water"
verification: {"visual": "the rails at 2434 follow the arch"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/bridge_arch_smoke.gd"
deep_check: "one view of 2434"
review: {"reviewer": "water-nobake-reviewer", "model": "claude-opus-5-6", "day": "2027-01-02", "sha": "7122af11ca", "verdict": "land", "check": ["bridge_arch_smoke"], "source": "independent subagent aac00df5b166413c5, read-only, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-water"]
stage: "handed-over"
branch: "fix/water-nobake2-0102@7122af11ca"
worktree: "mume3d-bugs-water-0102"
stage_note: "No bake. Review LAND on 7122af11ca. Landing gate ran on 4043abe6fe, the same files (git diff empty): 28 Python modules and 8 of 9 smokes pass, red only in old_kit_smoke (room 101801, known: MAPEDIT.1857, red in other branches too). handover_check refuses for the missing gate record of 7122af11ca alone; arch is held for bake0102 since 13:05."
assignment: {"session": "bugs-water", "name": "bugs-water", "machine": "archalpha", "worktree": "mume3d-bugs-water-0102", "branch": "fix/water-nobake2-0102@7122af11ca", "started": "2027-01-02T12:15:07Z"}
---

# FIX.2549 — An arched plank bridge keeps straight rails: a merged mesh is not cut before it is bent
## Goal and scope

Outcome: the rails and edge beams of an arched bridge rise with its deck.
Fact and owner: src/runtime/rooms/bridge_arch.gd (cut)

## Request and cause 2027-01-02

Capture rooms: 2434

Request: MAPEDIT.1858, "2434 lacks its railing".
Seen: the deck rises two units in its middle, its posts rise with it, the rails and the edge beam run straight and pass under the deck.
Cause: BridgeArch.bend moves a piece's points, so a long piece is cut into short stretches first. cut() knows BoxMesh and CylinderMesh. PropPrefabs folds the boxes of one look into one ArrayMesh, and cut() gives an ArrayMesh back as it came: a rail of sixteen units has points at its two ends only, where the arch lifts nothing.
Rule to hold: whatever mesh is bent, none of its edges runs further along the deck than SEGMENT.

## Acceptance

- At 2434 the rails follow the arch.
- A bent merged mesh has no edge longer along the deck than BridgeArch.SEGMENT.

## Validation

tests/bridge_arch_smoke.gd on a folded plank deck; one view of 2434. No bake.

## Independent review 2027-01-02 · 7122af11ca · water-nobake-reviewer

- reviewer: water-nobake-reviewer
- model: claude-opus-5-6
- day: 2027-01-02
- sha: 7122af11ca
- verdict: land
- check: bridge_arch_smoke
- source: independent subagent aac00df5b166413c5, read-only, 2027-01-02
- recorded_by: unregistered
