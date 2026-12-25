---
id: "FIX.1367"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "A made-up room up a tree beside a garden has the garden's ground under its deck"}
topic_plan: "self"
fast_check: "test_aloft_land.py"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Bug fix tickets", "Mapedits", "Sonnet worker of the Bugfixing session", "mume-9f"]
landed: "b2e4ce73c243 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "b2e4ce73c243", "verdict": "land", "check": ["test_building_fronts.py"], "source": "<storage>/topics/bugfixing-1223/review-1367.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "b2e4ce73c243 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1367 — The land rises under a room up a tree, so a branch stands on a hill
## Goal and scope

Request, the user's words:

- MAPEDIT.1354, 2026-12-02, 109989 On a Branch:
  > no quite on a branch and a cut in half by the platform

Outcome:

A room up a tree lays no land of its own. The ground there follows its neighbours, and the deck stands on the tree.

Area: land / trees. Priority: at least 40 of 181 rooms up a tree have such land.

### Symptom

109989 On a Branch is a land room with its own core at 5.02, and the garden 109990 below it is at -0.02. It has the tree model `tree_platform_eriador`.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: no file under `bake/land` or `bake/planes` mentions `aloft`, so the land treats the room as ground.
- The figure cut by the platform may be cured by the change of 2026-12-12 (one floor for a room up a tree). Not checked.

## Acceptance

- Made-up case: a room up a tree on storey 0 beside a garden has the garden's ground under its deck.
- 109989: ground near 109990's floor, feet on the deck, and the ways to 109990 and 109988 still meet.
- The list of the rooms whose land goes.

## Validation

- `test_aloft_land.py`: a made-up room up a tree beside a garden has the garden's ground under its deck.

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
on-a-branch:109989:orbit:340:0.45:40
```

## Decisions and evidence

- Map edits: MAPEDIT.1354
- FIX.1120 (a tree model with a deck; needs its picture). FEAT.170.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Finding 2026-12-23 (Mapedits)

Not fixed. 109989's floor 5.02 is wanted (the deck stands on the tree); the defect is that nothing under bake/land reads aloft, so the same floor is stamped as land. 44 aloft rooms have such land. A room that lays no land must also stop owning it in fine.stamped_rooms, land_lay, land_stage, story and ground_choice, so it wakes 5h and 5. Proposed design and the 44 rooms: <storage>/mapedit-batch/1223/reports/land.md. Offered to the Bake session.

## Note 2026-12-23

The hand-over of ae32f7d28c was sent by a worker by mistake and is withdrawn (2026-12-23). Open: independent review, before/after floors of all rooms, gate.

## Note 2026-12-23

Review of ae32f7d28c: HOLD. The land drops, but room_floor (ground_choice.py and ground_height.gd) then puts the deck of a storey-0 room on the land. Repair under way; not for the next bake's group until it is reviewed again.

## Note 2026-12-24

Review of 274a1d1df4: the fixed-floor rule (kind aloft) is cleared; HOLD because two hollow trunks would hang (109989:north room 109988, 17882:west house-1983). Decided by the Bugfixing session: the trunk stands on the ground and its way in is at the deck's height. Not in the next bake's group until reviewed.

## Note 2026-12-24

Acceptance, corrected wording: land goes from under 26 of the 44 rooms; the other 18 are drawn in their own space. At 7c36e557ef the two trunks stand on the ground, their way in at the deck's height; in review.

## Note 2026-12-24

House kit, 2026-12-24 (55d8243e5fdd): no conflict; land after feat/house-kit-all-1223, and write the code ledger in tools/found_gd/layout/rules_hash.gd again after merging it.

## Independent review 2026-12-23 · b2e4ce73c243 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: b2e4ce73c243
- verdict: land
- check: test_building_fronts.py
- source: <storage>/topics/bugfixing-1223/review-1367.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Reviewed LAND at b2e4ce73c2. Before the final gate: merge main with House kit's package, write the code ledger in rules_hash.gd again, and tie OWN_WAY_LEAST (aloft_fronts.py) to the one in tools/building_fronts_census.gd by a test. After its bake: b5-1367-floors.py, seat_under at most 11, pictures 109989, 11725, 17882 west, 107060-107061, 111335, 106097; look for side pieces standing in the two models.

## Note 2026-12-24

Smokes 5 of 5 PASSED at b2e4ce73c2 on the rented machine (building_fronts, building_front_row, ground_model_fixture, placement_contract, rules_build), 2026-12-24. Lands after feat/house-kit-all-1223.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

## Note 2026-12-25

After the bake of 12-25: seven of the 26 decks up a tree lie under the ground, two of them by 8. Followed up in FIX.1692.
