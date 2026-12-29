---
id: "MAPEDIT.1592"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Fornost reshaping"
verification: {"visual": "Both alley mouths line up with one narrow street, both adjoining doors remain reachable."}
topic_plan: "self"
fast_check: "Compare all shared intervals, collisions and exit widths in the changed block."
deep_check: "Inspect both approaches, the council and library doors and exterior preservation."
review: {"reviewer": "Fornost independent pre-application reviewer", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "b9f0a5255186", "verdict": "land", "check": ["test_edges_sides.py", "test_side_stretch.py"], "remaining": "Input spec only. Engine apply and visual inspection pending. Check shifted south edge of 3885, 102596 north door from 3895, both squares and street props.", "source": "storage/fornost-city29/review.md (reviewed spec SHA-256 decdd3f0c508422a84f9b76479827858518033beb5873bc091bd7f6e244f7547, exact contents of b9f0a52551)", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "handed-over"
branch: "mapedit/fornost-city-1229@2d83bee28e68f01fc3e375fc4305187834f80e0c"
worktree: "mume3d-fornost-city29"
stage_note: "For the internal Narrow Alley between Market and Arnor Square. Exactly four local plots changed, no drift, no clashes or disconnected ways. Independent review passed for the exact input spec, applied rows match the dry run. Verify both views, north garden and approach from 119803 after bake."
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-city29", "branch": "mapedit/fornost-city-1229@2d83bee28e68f01fc3e375fc4305187834f80e0c", "started": "2026-12-29T03:44:02Z"}
---

# MAPEDIT.1592 — Fornost city — straighten Narrow Alley between Market Square and Arnor Square and keep the shop and library entrances clear

## Request

The user, 2026-12-29, Fornost reshaping: "And go deep on the coty issues. There is a great twisted street, for example. Look for solutions, fix issues and bugs" and "With the walls, terrain if needed, but keep changes internal".

The two ends of Narrow Alley 3918 each miss its centre by 4 m in opposite directions. The connection from Market Square 3919 to Arnor Square 3894 is the one staggered narrow street found in the city. Preserve the expressly described turns elsewhere.

## Acceptance

- Both openings line up with the narrow walk through 3918. Keep the library 3917 and council 3884 entrances reachable and preserve both square approaches.
- No changes to exits, outdoor miniature, frame, gate, walls or terrain beyond this block.

## Validation

Capture rooms: 3918, 3919, 3894

Inspect the full street from both squares, Guild Street and the adjoining buildings. Compare every affected shared edge and check for overlap and lost doors.

## Edit and acceptance

Room hand positions via tools/place_by_hand.py in space:fornost-erain. Keep y, storey and outer edges. Transfer the east half of Guild Street 3895 to Arnor Square 3894, and the west half of 3885 to 3919. Undo by reverting these four hand rows to the parent of the ticket commit.

## Result and handoff

Pending verification.

## Independent review 2026-12-29 · b9f0a5255186 · Fornost independent pre-application reviewer

- reviewer: Fornost independent pre-application reviewer
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: b9f0a5255186
- verdict: land
- check: test_edges_sides.py, test_side_stretch.py
- remaining: Input spec only. Engine apply and visual inspection pending. Check shifted south edge of 3885, 102596 north door from 3895, both squares and street props.
- source: storage/fornost-city29/review.md (reviewed spec SHA-256 decdd3f0c508422a84f9b76479827858518033beb5873bc091bd7f6e244f7547, exact contents of b9f0a52551)
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Engine comparison, 29 December

The room_fingerprint.gd comparison with the same textures loaded on both sides shows 12 changed rooms, all in Fornost. 3918 north and south x offsets are both 0 m, formerly +4 and -4. The Library 3917, Council 3884 and Traveller's Shop 3925 match exactly. No changed room outside the city in the shared sample. One uninstalled house design warning common to both runs, distinct from those frontages. See storage/fornost-city29/alley-final.log and verified.log. Inspect the 119803 north approach after the package bake.

## Merged library entrance correction

Integration 6f56313aa2 exposed landmark clearance failures. f2a490d152 centres the Guild Street portico on the library entrance and restores actual full-size column spacing, Arcade material stacks and Palace scaffold offsets after rectangular room scaling. Both landmark tests pass. Supersedes unsubmitted 850f47ea77.
