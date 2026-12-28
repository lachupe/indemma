---
id: "FIX.1950"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "The guard reports a hand placement too close to a seeded place"}
topic_plan: "self"
fast_check: "the guard's own test"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/bugfixing-ten-all-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-all-1228", "started": "2026-12-28T02:10:20Z"}
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
review: {"reviewer": "Opus reviewer (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "2c94b1479a3d", "verdict": "land", "check": ["test_hand_exits_meet.py"], "source": "storage/bugfixing-ten-1227/review-1950.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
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

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-28 · 2c94b1479a3d · Opus reviewer (independent, read only)

- reviewer: Opus reviewer (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 2c94b1479a3d
- verdict: land
- check: test_hand_exits_meet.py
- source: storage/bugfixing-ten-1227/review-1950.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
