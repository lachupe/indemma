---
id: "MAPEDIT.1642"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Compare the wall faces below the battlements with the walk above and check each crowded room from its entrances"}
topic_plan: "self"
fast_check: "test_specs_apply.py and test_hand_exits_meet.py"
deep_check: "Verify wall alignment in plan and full-room views, walk gates and stairs after bake"
---

# MAPEDIT.1642 — Last Bridge Fortress — realign walls with battlements and give crowded rooms space

## Request

Request: “Add last bridge fortress for another re-layout review, i think. The walls do not quite match the battlement above. Some rooms are way too crowded. we need to fix this later”
Rooms / stable keys: space:the-last-bridge-fortress, whole fortress including Southern through Western Battlements (5633–5635), Above the Gatehouse (5636), gatehouse roof and armoury (5637–5638).
Expected result: The battlements sit convincingly on the walls below and players can move through furnished rooms without squeezing past props.

## Acceptance

- Overlay both levels in plan. Check the curtain walls and gatehouse supports against the walk above. Preserve intentional projections, openings and stair access.
- Identify crowded rooms by walking from each entrance. Check door swings, furnishings and space around stairs before changing footprints. Record a before and after placement table for affected cells.
- Verify approaches, connected exits and roof cutaways after the changes.

## Validation

Capture rooms: 5633, 5634, 5635, 5636, 5637, 5638

Include a view along the wall showing both levels together. Add full views of each crowded interior identified during review.

## Decisions and evidence

Deferred by request. No specific crowded interiors were named. Track the room 5615 down exit separately under MAPEDIT.1607.
