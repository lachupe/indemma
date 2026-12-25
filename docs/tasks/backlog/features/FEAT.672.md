---
id: "FEAT.672"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "every figure of a full room stands inside the measured roadway on narrow model decks; walk records match their models"}
topic_plan: "self"
fast_check: "tests/test_bridge_walk.py"
deep_check: "bridge_deck_crowd_smoke"
implementers: ["49575fe3-9902-4571-8172-26105700b251"]
landed: "df3fdc3b635f 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.672 — Narrow bridge models: the walkable area read from the model's own roadway (width between parapets, arch), people in files on it
## Goal and scope

Request: the user, 2026-12-19, during the bridge model batch (2026-12-19-bridges):
> Do mind, narrow bridge requires playable area adjustment. Do we have to tools for that done?
> Do we have players scaling if too many land in a small playable area?
> If not - add both as tickets, mentioning narrow bridges. But keep going and adding

Outcome: a bridge drawn by a model gets the walkable area its roadway really has. Today BridgeModel.make()
(src/runtime/rooms/bridge_model.gd) sets the deck's width (ObjectBridges.WIDTH_META) from the model's whole bounding box across,
capped at WayShape.deck_width(): parapets, banisters, root plates and arch walls count as walkable, and the walk height is the highest
point near the middle (WALK_ALONG/WALK_ACROSS), not the curve of an arched roadway. ObjectBridges.deck_rect() and Walker.floor_rect()
then place people on that rectangle. Narrow pieces of the 2026-12-19 batch are the first users: the narrow weathered stone footbridge
(118738, about 1.5 m), the fallen trunk (21229, 116166), the elven bridges (105228 "very narrow"), the web bridge (108045).
Needed: a per-model walkable width (and arch profile) measured from the model or set in its install record, used by deck_rect and the
walk; people in single or double file along the length on such a deck (FEAT.124 point 2: "narrower bridges must still place everyone
entering the room on them"). A tool to measure and record it when a bridge model is installed.

Depends on: FEAT.124; FEAT.673 (crowds on a small area).

## Acceptance

- Each installed bridge model has a walkable width and height profile from its roadway, recorded at install.
- On a narrow model deck the player, group, mobs and items all stand on the roadway, none on a parapet or in the air.

## Validation

Test-only checks: tests/test_bridge_walk.py (the measurer on a deck with parapets, a round trunk and an arch; every bridge
model's `walk` equals its model's measure), bridge_placeholders_smoke (BridgeModel stands people on the walk's width and
level part, the roadway's top at the walk; a model with no walk is no deck), bridge_deck_crowd_smoke (14 figures on the
narrow decks 118738, 2.0 m, and 21229, 1.4 m, all on the roadway, items too). Off-screen pictures of 118738 and 21229: not taken.

## Decisions and evidence

- 2026-12-19, the user (quoted above). Today's state checked in the code the same day: width from the model's box, no file layout.

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: claude/feat-673-672-walkable-2c0312 @ df3fdc3b63
Implemented: tools/meshy_kit/bridge_walk.py measures width, across, top, level and profile from the roadway's upward faces,
recorded as `walk` in imported_pieces.json (install.py too); BridgeModel reads it (the vertex scan walk_top is gone);
items held on the walkable rect (Walker.hold_on_floor). Facts row bridge.model_walk.
Validation: plain quick_gate PASSED on the laptop; bridge_deck_crowd_smoke run: narrow decks green.
Next action: land; then MAPEDIT.1476 (three models short of the 2.5 m clearance below, 5549 newly by 0.04 m).
Blockers / unverified: walking an arch's own curve (people only on its level part today; the profile is recorded, unused);
no pictures taken.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
