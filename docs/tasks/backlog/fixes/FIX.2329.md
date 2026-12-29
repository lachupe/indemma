---
id: "FIX.2329"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Living wood follows the room descriptions without replacing cut timber, stone or open platforms."}
topic_plan: "self"
fast_check: "tests/test_elven_living_wood.py"
deep_check: "Replay actual kit selection on room frames."
---

# FIX.2329 — Give Elven dwellings grown from living trees the bark and bough wall kit
## Goal and scope

User on 29 December 2026 in House kit Rivendell — “Keep going, please. Have the workers go through Lorien and the other elven places and use this kit wherever it fits the room descriptions. Keep ost-in-edhil out tho.”

## Acceptance

- A room grown from the living tree uses bark and interwoven boughs where the walls are called for.
- Retain built timber, stone, open platforms and unrelated interiors. Treat a tree prop or a tree in the room name alone as insufficient.

## Validation

Run tests/test_elven_living_wood.py. Check actual walls and unobstructed exits in the installed world.

## Decisions and evidence

Reuse the approved full and half wall models in 3cb32ec695. Retain the layout, exits and material distinctions in the room descriptions.
