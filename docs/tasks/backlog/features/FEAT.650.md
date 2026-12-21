---
id: "FEAT.650"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "self"
---

# FEAT.650 — The hill entrance's look: an old hill, a sinking way in, a dark oval opening and a door leaf
## Goal and scope

Request: the user, 2026-12-16, on the natural hill FIX.1173 lays where a cave's cell beyond is free (ADR 0401): "Yeah, I like the
idea - old hill, lowering entrance, dark oval entrance, plus a door leaf or so."
Outcome: the way into such a hill reads as an old, worn hill whose way in sinks down to the opening, the opening a dark oval, with a
door leaf beside or in it. The hill's shape is FIX.1173's (bake/planes/mouth_land.py knoll_lift()); this ticket is the opening's frame
model and the sunk approach. Not the small rock on taken cells, not built doors.
Depends on: FIX.1173.
Constraints: ADR 0401; a cave mouth draws no leaf of its own today (src/runtime/rooms/cave_mouth.gd: the way's leaf is WayObject's),
so the leaf is either the frame model's own part or a WayObject decision, never a second writer of the way's leaf; E21 (no mouth makes
a cliff of its own); model process docs/current/model-process.md (request row first, reuse check).

Fact and owner: wayin.drawn (bake/planes/mouth_choice.py:drawn_table) for which ways get the hill frame; the frame pick is
bake/planes/mouth_relief.py hill_frame(). The leaf: check `tools/facts.py who` for the way leaf's owner before deciding.

## Acceptance

- A hill-laid way (mouth_seats.json `hill`) shows a dark oval opening set low in the hill, the approach sinking a little to it, and a
  door leaf; seen from the road and at the threshold.
- Hill ways only; knobs and laid rock faces unchanged.

## Validation

Pictures of 2972 north and one other hill way after the bake; mouth tests (tests/test_mouth_relief.py, tests/test_mouth_frames.py).

## Decisions and evidence

- The user's words above (2026-12-16). Today hill_frame() picks the smallest `hump` model, Way_Cave_Mouth_Narrow (square-ish opening).

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: indemma-request-model reuse check for an oval hill opening with a leaf; then a model row and the frame wiring.
Blockers / unverified: FIX.1173 lands first.

## Refresh 2026-12-22

Ready: FIX.1173 (a full entrance for single-room caves) landed as 8cfaff737d, 2026-12-17, not verified yet.
