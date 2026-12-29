---
id: "MAPEDIT.1643"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "01a2bf6d-e61c-7123-83cc-695339a64851"
verification: {"visual": "Check west returns, the joined gatehouse, street and doorway clearance and wall finishes in the new world"}
topic_plan: "self"
fast_check: "test_specs_apply.py and targeted house kit and layout tests"
deep_check: "Walk the city in the release build"
stage: "handed-over"
branch: "mapedit/fornost-rest-29"
worktree: "mume3d-fornost-rest"
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "01a2bf6d-e61c-7123-83cc-695339a64851", "machine": "archalpha", "worktree": "mume3d-fornost-rest", "branch": "mapedit/fornost-rest-29", "started": "2026-12-29T15:24:01Z"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "fornost"]
review: {"reviewer": "restreview2", "model": "Codex", "day": "2026-12-29", "sha": "d2bb2f2bfc39", "verdict": "land", "check": ["test_side_compose.py", "test_fornost_round2.py", "test_wall_wear.py", "test_street_fronts.py", "structure_dial_smoke"], "source": "storage/fornost-castle29/rest-review2.md and rest-review1.md", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851"}
---

# MAPEDIT.1643 — Fornost — western perimeter, gatehouse, street widths and remaining legacy walls

## Request

Request: “Ok, continue with the rest of Fornost while waiting for the bake. Western wall, gatehouse, street widths and remove all the remaining old wall kit. Work in parallel.”
Rooms / stable keys: space:fornost-erain including the western crossing 3902, gate 3855, King's Road 3862, Short Street 3913 and 3923 and connected lanes.
Expected result: Follow the 29 December Fornost street and placement study. Keep the work internal per ADR 0597. Preserve both 13.8 m towers and Minas beyond the river per ADR 0591.

## Acceptance

- Close unintended western gaps and preserve the guarded crossing.
- Join the gatehouse and curtain wall while keeping doors and approaches usable.
- Narrow the streets according to the study with room for side entrances.
- Audit and replace remaining legacy wall kits across the instance while respecting named finishes.

## Validation

Capture rooms: 3902, 3855, 3854, 3862, 3913, 3923

Compare approaches from both sides, wall returns and whole rooms in the next package. Check source ownership, generated geometry, wall selections and opening clearances before handover.

## Independent review 2026-12-29 · d2bb2f2bfc39 · restreview2

- reviewer: restreview2
- model: Codex
- day: 2026-12-29
- sha: d2bb2f2bfc39
- verdict: land
- check: test_side_compose.py, test_fornost_round2.py, test_wall_wear.py, test_street_fronts.py, structure_dial_smoke
- source: storage/fornost-castle29/rest-review2.md and rest-review1.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Release evidence for the city pass

Branch mapedit/fornost-rest-29 at d2bb2f2bfc, based on the integrated Minas pass 4fac1a4f8b. Four hand enclosure sides plus the restored Ancient Gardens wall, a 6 m stone gate passage with two 2.8 m end openings and the west tower foot. 34 outdoor street profiles, seven new blind frontages and visible road wear on retained kerbs. Profiles change travelled width, existing plots remain. Measurements in storage/fornost-castle29/streets.md, west.md, gate.md and remaining-walls.md. The gate grilles are surface detail. The 228-room audit finds no legacy model path on 641 distinct projected horizontal edges, including the modern curved arch from 3777 north. It uses pre-refresh sky inputs. Recheck the live package with verify-package.py and verify-walls.py in that folder, then inspect the west crossing, gate, road and Short Street in the same capture batch as Minas. Verify 45 resized openings, secret access and grouped lids. Shared door leaves and pillar components remain.
