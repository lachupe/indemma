---
id: "FIX.2182"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2ba4d-b192-75e2-bff2-b749acf4a276"
verification: {"visual": "Hall torches clear reliefs and piers, locksmith keeps seven shelves"}
topic_plan: "self"
fast_check: "dwarven_hall_smoke"
deep_check: "side_draw_smoke"
review: {"reviewer": "codex-placement-review", "model": "Codex high", "day": "2026-12-28", "sha": "73a015a3878d", "verdict": "land", "check": ["dwarven_hall_smoke"], "source": "storage/ered1228/placement-review.md and placements.json.gz. Lossless engine comparison for 50 rooms.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276"}
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
stage: "baking"
branch: "fix/dwarf-overlaps-1228"
worktree: "mume3d-dwarf-sites-1228"
stage_note: "package nb7"
assignment: {"session": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "name": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "machine": "archalpha", "worktree": "mume3d-dwarf-sites-1228", "branch": "fix/dwarf-overlaps-1228", "started": "2026-12-28T14:46:37Z"}
---

# FIX.2182 — Keep fittings clear of dwarven wall piers and reliefs without dropping shelves
## Goal and scope

The user on December 28 requested “Once the bake lands, go over the screenshots again. Check ceilings, props and the ramp, fix the overlaps and show me the results.” This fix covers the props. FIX.2181 covers ramp visibility. Keep the existing fitted-hall selection and the relief size under ADR 0107.

## Acceptance

- In room 31 torches clear both the dwarf relief and the piers.
- Keep the seven shelves in 70 and the paths clear.

## Validation

Capture rooms: 31, 70

Run dwarven_hall_smoke for both sides, review the engine placements for the 50 rooms in the house kit comparison, and inspect the same eye-level views again.

## Decisions and evidence

The nb5 view in storage/ered1228/postbake/ruby-cross.png shows torches crossing the ruby trims. Simply rejecting blocked slots loses three shelves in the locksmith shop. Shift the candidates between piers and keep wall art occupied when trying the placement again.

## Handoff / resume

Review the placement comparison and the new views before landing.

## Independent review 2026-12-28 · 73a015a3878d · codex-placement-review

- reviewer: codex-placement-review
- model: Codex high
- day: 2026-12-28
- sha: 73a015a3878d
- verdict: land
- check: dwarven_hall_smoke
- source: storage/ered1228/placement-review.md and placements.json.gz. Lossless engine comparison for 50 rooms.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276
