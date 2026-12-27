---
id: "FEAT.834"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The western tower and its covered balcony are distinct from nearby houses", "scenario": "Climb and descend the tower without blocking the entrance"}
topic_plan: "docs/plan/bree-art.md"
fast_check: "Check both rooms have one matching crown and clear openings"
deep_check: "Inspect from garden, road and balcony and check neighbour and cutaways"
---

# FEAT.834 — Bree western hill — give the Sorcerer’s Stone Tower and its covered balcony a landmark silhouette
## Goal and scope

27 Dec 2026, user on the missing western skyline landmark
“But whyyy?
This is obviously one of the highlights of the city. Mage tower, may be also armourer and weaponsmith”

The tower is part of FEAT.633. Follow the city house kit plan, the room readings for 117694 and 117695 and the existing Bree crown owner tools/house_lab/bree_crowns.py. Keep the two floors stacked at 4.7 and 9 m. The two shops are a separate inspection.

## Acceptance

- Give the tower a distinct silhouette above the hill, with a five-foot stone base, timber frame, arched east approach, covered balcony and west railing. Check it from the garden and the road.
- Retain the single shared footprint, both exits and upper landing. Keep the neighbour 117690 and east guard tower independent. No extra generic roof, blocked stair or cutaway regression.

## Validation

Check generated membership and roof ownership with test_house_drawers_ratchet and small_town_smoke. Inspect the garden 117668, road 117091 and balcony in game.

## Decisions and evidence

Both rooms were on SKIP_ANCHORS since d801ec83fd. The balcony belongs to the same tower.
Capture rooms: 117668, 117091, 117695
