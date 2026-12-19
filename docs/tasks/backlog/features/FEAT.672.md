---
id: "FEAT.672"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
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

A smoke placing a full group plus mobs on a narrow model deck (the trunk, the weathered stone footbridge) finds every one on the
roadway; off-screen pictures of 118738 and 21229.

## Decisions and evidence

- 2026-12-19, the user (quoted above). Today's state checked in the code the same day: width from the model's box, no file layout.

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: none
Implemented: ticket only.
Validation: none.
Next action: measure the batch's narrow models once installed.
Blockers / unverified: none
