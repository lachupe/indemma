---
id: "FIX.1950"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The guard reports a hand placement too close to a seeded place"}
topic_plan: "self"
fast_check: "the guard's own test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "cceda91f4f1a 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "2c94b1479a3d", "verdict": "land", "check": ["test_hand_exits_meet.py"], "source": "storage/bugfixing-ten-1227/review-1950.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "cceda91f4f1a 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1950 — The separation guard of hand placements does not read the seed layer
## Goal and scope

Outcome: the guard that keeps hand placements apart also counts the places the seed layer gives, so a hand placement cannot be put onto a seeded one unseen.
The ticket was filed with a title only: first find the guard and the seed layer it misses, name both by file and line, and give a case where it matters. If there is none, say so and change nothing.
Constraints: no hand placement of the user moves; no bake.

## Acceptance

- The guard and the layer it did not read are named here by file and line, with the count of places affected today.
- A hand placement too close to a seeded place is reported by the guard; one far enough is not.

## Validation

The test that owns the guard, with a case for a seeded neighbour that fails on the old code.

## Decisions and evidence
Guard: tools/hand_exits_meet.py `separated` (fed by data/overlays/layout_hand.json alone until this fix). Layer it missed: data/overlays/pandora_seed.json (bake/shared/overlay_defaults.py).
Now over_seed() lays the hand layer over the seed through room_overlay.layer(), the merge the load uses. Counted 2026-12-28 on the shipped data: 55 separated pairs with the seed, 56 without; 17 more pairs are judged.
New and real: 74858-11636 (gap 0.375 cells), 37905-37906 (gap 1.25). Gone because they do meet: 7680-7681, 11673-11674, 11674-11675. No placement was moved.
No seed position is required or frozen: one side of a reported pair is always a hand line. Review: storage/bugfixing-ten-1227/review-1950.md.

## Handoff / resume

Updated: 2026-12-28 CET
Commit: branch fix/bugfixing-ten-nobake-1228
Implemented: over_seed() in tools/hand_exits_meet.py; the ceiling in tests/hand_exits_meet_ratchet.json lowered from 58 to 55
Validation: test_hand_exits_meet green Logs: storage/bugfixing-ten-1227/.
Next action: land
Blockers / unverified: a `spaces` row in the seed layer is not read by room_overlay.layer(); none is rejected today

## Independent review 2026-12-28 · 2c94b1479a3d · Opus reviewer (independent, read only)

- reviewer: Opus reviewer (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 2c94b1479a3d
- verdict: land
- check: test_hand_exits_meet.py
- source: storage/bugfixing-ten-1227/review-1950.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
