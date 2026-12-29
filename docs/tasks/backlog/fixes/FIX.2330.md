---
id: "FIX.2330"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The tower spiral and carved flights retain their materials with Elven ornament and the two garden flights reach the upper bridge."}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "elven_lids_map_smoke"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
landed: "81ef2ba1cdbc 2026-12-29"
landed_work: "a1bb949ad2fa"
review: {"reviewer": "stairsreview", "model": "Codex", "day": "2026-12-29", "sha": "97cc9e623b58", "verdict": "land", "check": ["test_way_kinds.py", "kit_stair_smoke", "elven_lids_map_smoke"], "source": "storage/topics/rv-outdoor-28/stairs-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "81ef2ba1cdbc 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2330 — Give Rivendell's tower spiral and carved wooden flights the Elven stair treatment
## Goal and scope

User on 29 December 2026 in House kit Rivendell — “The curved bridge was somewhere on the north side of the main building. Do you have this one covered? With nice stairs up and down? Nice stairs everywhere in the city_”

## Acceptance

- Give the northern entrance spiral, rich-carved wooden staircase and oak flight the appropriate Elven detail. Retain the wood or stone, the existing exits and landing clearance.
- Keep the High Garden and Winding Building approaches fitted to the bridge. Leave ladders and naturally cut paths distinct from the carved stairs.

## Validation

Run kit_stair_smoke and elven_lids_map_smoke. Check both landings in the walk after the bake.

## Decisions and evidence

See storage/topics/rv-outdoor-28/stairs-city.md. Preserve room connections and fit the detail within the existing flight.

## Independent review 2026-12-29 · 97cc9e623b58 · stairsreview

- reviewer: stairsreview
- model: Codex
- day: 2026-12-29
- sha: 97cc9e623b58
- verdict: land
- check: test_way_kinds.py, kit_stair_smoke, elven_lids_map_smoke
- source: storage/topics/rv-outdoor-28/stairs-review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
