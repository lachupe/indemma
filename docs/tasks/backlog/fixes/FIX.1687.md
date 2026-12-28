---
id: "FIX.1687"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "112226 west and 119310 north seen from outside show their own way in"}
topic_plan: "self"
fast_check: "tests/test_wayin_drawn.py, tests/test_city_ring.py"
deep_check: "entrance_position_smoke and cave_mouths_smoke after the bake"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "63a9981668fe 2026-12-26"
landed_work: "9fa97ec7598a"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1687 — A palisade ring gate's own way in (3902 west, 3933 east) draws nothing but the bake does not record it as none
## Goal and scope

Request: found by the Bake session on 2026-12-25, a red in entrance_position_smoke; no words of the user.
Outcome: a palisade ring gate that hangs its own gate is recorded as `none` with the side's reason, and every drawn face of a way into a place has its word.
Constraints: the bake decides what a way in draws, the game only reads it. No rule by room number.

Fact and owner: `wayin.drawn`, bake/planes/mouth_choice.py drawn_table(); unchanged.

## Acceptance

- mouth_seats.json `drawn` says none, with the side's reason, for 3902:west and 3933:east.
- Every portal.spaces face with a look other than none has a row.
- "This gate hangs its own gate" is one rule for step 5 and step 7s, or a test holds the two together.
- Only two ways change what is drawn: 112226:west and 119310:north, from the fallback opening to the free rock with its opening.

## Validation

Capture rooms: 112226, 119310

test_wayin_drawn.py, test_city_ring.py. After a bake: entrance_position_smoke, cave_mouths_smoke, and pictures of 112226 west and 119310 north from outside.

## Decisions and evidence

- 2026-12-25, the Bake session: all portal.spaces faces, the two cave mouths included, since they showed a fallback only because their word was missing.
- The rows that change: <storage>/bake-review-1221/fix-1687-changed-ways.md. Review of 5f67a556e4: HOLD, <storage>/bake-review-1221/review-1687.md.

## Handoff / resume

Updated: 2026-12-25 14:00 (Europe/Berlin)
Commit: 9fa97ec7598a32d797be694247c80dcd5640bdfc on fix/1687-1225 (holds fix/bugfixing-joint-1225f @ d5fb8a5583)
Implemented: the rule, the rows and the repairs of both reviews
Validation: on the merged branch test_wayin_drawn, test_city_ring, test_ring_gates_baked, test_mouth_land, test_entrance_fronts, test_building_fronts; on the shipped world the same 80 rows change and none is lost; no Godot, bake or gate
Next action: the bake of 2026-12-25 evening, then the smokes and pictures named above
Blockers / unverified: needs a bake

## Note 2026-12-25

entrance_position_smoke: undrawn but worded 3902 west model, 3933 east. The ring gate's side row hangs its own gate, so the client rightly draws no way in; mouth_seats.json says model for 3902:west and has no row for 3933:east. Older than nb1224c (a worker's reading of the packs). bake/planes/entrance_fronts.py drawn_none words none only for piece side; bake/planes/mouth_choice.py ways_in() makes rows for the edge's faces a and b only. Proposed: none with the side's reason where the side row hangs its own gate, and a row per face in portal.spaces. Needs a bake.

## Look 2026-12-26 after nb2256

112226 west and 119310 north looked good on main after the nb2256 landing (ca7a9daceb). No independent review or named check run yet, so it stays needs-verification.

## Note 2026-12-26

entrance_position_smoke and cave_mouths_smoke pass on main f330f17c58 (rented, results main-1226-094013-38170, not cached). Still to do: a look at 112226 west and 119310 north from outside, taken in one round with FIX.1693 and FIX.1694 after the next bake.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
