---
id: "FIX.2181"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Both ends of a sloping underground hall are visible at eye height without a dark cut across the entrance."}
topic_plan: "self"
fast_check: "town_hillside_smoke"
deep_check: "Inspect 97313 eyes west and 97325 eyes east after a bake"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276", "01a2bd19-33c9-7580-85e2-4a0a38a27d44", "Dum Khazdul ramp visibility"]
landed: "654678eb5f56 2026-12-29"
landed_work: "dc537ab62a61"
review: {"reviewer": "codex-ramp-review", "model": "Codex high", "day": "2026-12-28", "sha": "0d6fc23d14ae", "verdict": "land", "check": ["town_hillside_smoke", "instance_surround_smoke"], "source": "storage/ered1228/ramp-review.md, changes carried unchanged on dc537ab62a. 30 hillside tests passed.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "landed": "654678eb5f56 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2181 — Keep the sloping hall to Dum Khazdul visible from both floors
## Goal and scope

Request: The user, 2026-12-28, “Once the bake lands, go over the screenshots again. Check ceilings, props and the ramp, fix the overlaps and show me the results.”
Outcome: Keep the ramp’s floor and the adjacent hall visible from each other. Preserve the existing layout and avoid revealing unrelated rooms.
Depends on: FEAT.844
Constraints: ADR 0543 keeps both ends of a sloping way connected.

Fact and owner: town.hillside in bake/inputs/hillside_spec.py. InstanceSurround consumes the window’s selected rooms.

## Acceptance

- The rock surrounding a storey clears an adjoining landing on another storey wherever the window shows it.
- A different storey, hidden room or unrelated neighbour cannot open the surrounding rock.

## Validation

Capture rooms: 97313, 97325
Check: town_hillside_smoke and tests/test_hillside.py

## Decisions and evidence

Both settled first-person views on a3dc2e22ee show a blocked entrance. MapWindow and SideDraw include the neighbouring room while InstanceSurround omits it.

The published layout has a single floor height but lacks relief and edge for the explicitly graded indoor room. Preserve the profile computed by the hillside reader for that room, leave ungraded indoor rooms level, and use the window’s selected rooms to cut the surround at both ends.

## Handoff / resume

Updated: 2026-12-28 CET
Commit: 0d6fc23d14 on fix/dwarf-ramp-1228, for integration by the Dwarven Kit lead.
Next action: Run both checks and inspect the two approaches after the next shared bake.

## Independent review 2026-12-28 · 0d6fc23d14ae · codex-ramp-review

- reviewer: codex-ramp-review
- model: Codex high
- day: 2026-12-28
- sha: 0d6fc23d14ae
- verdict: land
- check: town_hillside_smoke, instance_surround_smoke
- source: storage/ered1228/ramp-review.md, changes carried unchanged on dc537ab62a. 30 hillside tests passed.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## Visual follow-up

A 97313 grade trial at dc537ab62a measured both landings correctly. An obstruction remains in 97325 and shows up in the player's opposite view too. Track that obstruction with 61 and 69 under FIX.2197. Do not mark the visual check passed from floor heights alone.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
