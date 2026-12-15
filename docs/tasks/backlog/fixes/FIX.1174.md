---
id: "FIX.1174"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No interior walls visible from the street before entry or after exit", "scenario": "Interior walls appear on entry and remain available between rooms"}
topic_plan: "self"
fast_check: "Inspect actual interior wall visibility outside, inside and back outside in space_shell_smoke"
deep_check: "Check fading, reload and a second model-covered miniature with a visible street wall"
---

# FIX.1174 — Hide miniature interior walls outside, reveal on entry and hide again on exit
## Goal and scope

User clarification, 2026-12-15, on the street view from the Sign of the Prancing Pony Inn 117078

> One bug is that the walls should not be drawn until you enter the miniature.

## Covers

| Report | Evidence |
| --- | --- |
| FIX.1172, Pony street view, request 58af840149f616f500ed6ef091120bc2 | “And i also just realized that the WALLS around the pony inn are the walls of the INNER ROOMS. This broke down some time ago.” |

## Request picture

<keep>/finds/request-pictures/FIX.1174.webp

## Acceptance

- Outside a miniature covered by a building model, no interior wall draws, including when the camera fades the model. The entrance, exterior model and adjacent street walls retain their normal behaviour.
- Entering reveals the interior walls. Moving between rooms keeps them available. Returning outside hides them again, including after reload.
- Prove this with the Pony before conversion and retain coverage on another miniature. Converting the Pony to town scale cannot resolve this ticket.

## Investigation

LocalSpaceRoot.apply_shell in src/runtime/world/local_space_root.gd already toggles room views based on under_shell. The street screenshot shows extra walls. Identify the actual geometry and its owner before changing anything. Check for geometry rendered independently of the room view and for later visibility changes. Preserve ordinary unshelled buildings.

## Validation

Extend space_shell_smoke to observe the rendered wall geometry through the full transition. Its current room visibility assertions alone cannot rule out a separately drawn wall. Compare street, inside and return captures at the same camera angle, then repeat on a retained miniature.

Capture rooms: 117078 117079 117610
