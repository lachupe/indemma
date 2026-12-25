---
id: "FEAT.274"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "d85ed13fc05e 2026-12-21"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.274 — S1 Words-first look resolver: one order for every look choice (room name, room words, instance reading, door name, culture, terrain fallback)

## Goal and scope

S1 Words-first look resolver. Root found on the user's walk: a COARSE CATEGORY picks a stock piece before the room's own words are read, and the stock piece is drawn as if it were right (INDOORS -> house, culture mannish -> town house, shown portal -> arch, door kind plank -> grey slab, instance -> one stock model).

One order for every look choice: room name > room words > instance reading (type/culture/state/parts) > door name > culture > terrain/category fallback. Fallbacks only when nothing above speaks. This is the source-level fix of the classes in FIX.482-FIX.485 (Principle 1: remove the class at its source).

## Acceptance

- One resolver API used by every look choice (floor, walls, way-in, instance icon); the old per-category paths deleted, not kept beside it.
- A contract test forbids a category deciding a look when a higher source names something else; counts from FEAT.275 fall.

## Validation

Contract test + `tools/quick_gate.sh`; start with the 5 known cases (17827, 12864, 12742, 12780, 12998).

## Decisions and evidence

Evidence: FIX.482 (17827, 217 rooms), FIX.484 (12864), FIX.485 (12742), FIX.483 (12780, 13351, 12998). Source: HANDOVER-2026-11-13, systematic findings S1. Design first (Opus), then slices.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: design the resolver order against the current look code; slice by look family
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main

## 2026-12-20 Model selection

First implementation slice pushed to feat/model-evidence-274 @ ac48c279853b74c8f6ff6d94f256dea630651de8. Door models now own the Python family choice for portals and in-place buildings. Read the inside description and matching confident site before regional defaults. Protect hand choices. Added shared Python/GDScript fixtures and ban on duplicate Python choosers. Read-only evidence corrects FEAT.275: 7 named inns, 5 halls misrouted by the old vocabulary. House Kit correction 2d2a13d248ac. No tests, gate, bake or captures while frozen. After clearance run test_edges_portals, test_edges_houses, test_transform_edges and entrance_models_smoke with parity, check storey requests and room cards on the new bake. Remaining scope includes upstream space.kind evidence for settlement icons, and the separate floor and wall rules in coordination with House Kit.

## 2026-12-20 Settlement icons

Pushed feat/model-evidence-274 @40077a490049395ce33478ed7e5418b51580fb48. Stored generic icons outranked the room guess and the layout never consulted the instance reading. Cobblestone Road and Fording the Isen illustrate the two paths. Full layout and both local portal rebuilds use trusted whole-space evidence over house/hut only. Village uses village, town/city use town, fort uses keep/gate. Preserve authored choices, specialised shapes and mixed sites. House Kit notified. DeepSeek readers traced selection and reviewed wiring. git diff --check clean. General test freeze holds tests/test_edges_portals.py, layout and portal tests, fact checks, fresh review and post-bake FEAT.275 comparison.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
