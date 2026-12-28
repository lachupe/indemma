---
id: "FIX.2239"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Root treads sit in the drawn slope from either side. Keep the route and exits intact."}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "Inspect both approaches on the installed hillside"
---

# FIX.2239 — Rivendell pine trail lacks the root steps between 8044 and 8003
## Goal and scope

Request from House kit chat, 28 December 2026. “Keep going on the three outdoor stair connections in Rivendell, please. Can we still get them into tomorrow's bake?”
Outcome. Make the steep root steps between 8044 and 8003 visible on their hillside. Retain the existing exits, arrow cues and travel.
Depends on MAPEDIT.1587 for the installed hillside check. Respect ADR 0586.
Fact and owner. way.mouth in src/runtime/rooms/way_mouth.gd opening remains unchanged.

## Acceptance

- Draw roots across the trail only where the text describes root steps. No duplicate geometry or floating ends.
- Preserve all other paths and both directions of travel.

## Validation

Capture rooms: 8044, 8003
Check way_placement_smoke and inspect both approaches after bake.

## Decisions and evidence

Read data/map/rooms/008.txt. Both ends describe roots and branches as steps. The slope renders no treads. See storage/topics/rv-outdoor-28/roots.md.

## Handoff / resume

First pass on the trail dressing. No separate bake.
