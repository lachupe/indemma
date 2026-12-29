---
id: "FIX.2330"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
verification: {"scenario": "The tower spiral and carved flights retain their materials with Elven ornament and the two garden flights reach the upper bridge."}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "elven_lids_map_smoke"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
stage: "in-progress"
branch: "fix/rv-stair-coverage-29"
worktree: "mume3d-rv-stair-coverage-29"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-rv-stair-coverage-29", "branch": "fix/rv-stair-coverage-29", "started": "2026-12-29T13:59:34Z"}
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
