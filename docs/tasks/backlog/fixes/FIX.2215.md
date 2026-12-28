---
id: "FIX.2215"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2ba4d-b192-75e2-bff2-b749acf4a276"
verification: {"visual": "The vaulted aisle has no plank or sky gap."}
topic_plan: "self"
fast_check: "ceiling_halls_smoke"
deep_check: "Inspect 97325 eyes west and 97326 eyes east for a continuous vault."
stage: "in-progress"
branch: "fix/dum-vault-1228"
worktree: "mume3d-dwarf-sites-1228"
assignment: {"session": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "name": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "machine": "archalpha", "worktree": "mume3d-dwarf-sites-1228", "branch": "fix/dum-vault-1228", "started": "2026-12-28T18:45:50Z"}
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
review: {"reviewer": "codex-vault-check", "model": "Codex high", "day": "2026-12-28", "sha": "5d06344823e7", "verdict": "land", "check": ["dwarven_hall_smoke", "ceiling_halls_smoke"], "source": "storage/ered1228/vault-review2.md and vault-review1.md. Added the requested ground rows in the test at 5d06344823.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276"}
---

# FIX.2215 — Let the vault continue over the open Dum Khazdul aisle without a straight panel across it
## Goal and scope

The user, 2026-12-28, on the west-facing capture of 97325

> Dum khazdul has this straigh plain "mountain" plank in upper part if the screen. Does nit fit well

## Acceptance

- Carry a matching stone vault through the open aisle without a straight slab at the room boundary.
- Keep end faces at closed walls, differing heights and partial openings. Preserve the existing pillars, graded floor and the canopy clearance from FIX.2197.

## Validation

Capture rooms: 97325, 97326

Compare the west view at eye height with <storage>/ered1228/headroom/checked/descent-west.png. Check looking back through the same join.

## Independent review 2026-12-28 · 5d06344823e7 · codex-vault-check

- reviewer: codex-vault-check
- model: Codex high
- day: 2026-12-28
- sha: 5d06344823e7
- verdict: land
- check: dwarven_hall_smoke, ceiling_halls_smoke
- source: storage/ered1228/vault-review2.md and vault-review1.md. Added the requested ground rows in the test at 5d06344823.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## View check

Verified the plank is gone at 97325 looking west and 97326 facing east, with continuous vaulted stone overhead. See storage/ered1228/dum-khazdul-vault.zip and storage/ered1228/vault2. Views at 5d06344823 on nb5, tree identical to 8e5e366539 (ticket trailers only). Recheck the separate dark east ramp entrance after the grade bake.
