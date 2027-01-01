---
id: "FIX.2460"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The door 110582:east|110583:west shows one set of leaves in every frame while its house is learnt"}
topic_plan: "self"
fast_check: "gate_unknown_beyond_smoke"
deep_check: "landing gate"
track: "Bugfixing"
landed: "ce66b7330397 2027-01-01"
landed_work: "ce66b7330397"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Gemini Neon", "day": "2027-01-01", "sha": "ce66b73303", "verdict": "land", "check": ["gate_unknown_beyond_smoke"], "source": "<storage>/topics/bugfixing-1230/reviews/review-375.md", "landed": "ce66b7330397 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
---

# FIX.2460 — A house's door shows no leaf after the house is learnt from its street
## Goal and scope

Request: found by the Performance session on 31 December 2026 while testing PERF.317; no request of the user.
Outcome: with Discovery on, the door of a house hangs its leaves from the street both before and after the house becomes known, without a frame between that shows none.
Depends on: none
Constraints: one way hangs the leaves of a door, from either side.

Fact and owner: the row of docs/contracts/facts.json whose drawn_check is tests/gate_unknown_beyond_smoke.gd

## Acceptance

- Standing in the street 110582 with the house 110583 unknown, learning the house keeps one set of leaves on the door in every frame.
- gate_unknown_beyond_smoke passes on the baked map without a loosened check.

## Validation

gate_unknown_beyond_smoke, then the landing gate.

## Note 2026-12-31

Found by the Performance session. On main 2081f0838b gate_unknown_beyond_smoke fails twice, in house_doors_seen_from_the_street: 110582:east|110583:west from the street 110582, the house learnt: leaves per frame [1, 0], and no way hangs the leaves afterwards (got 0, expected 1). So with Discovery on, a door seen from the street loses its leaves the moment its house becomes known. The last run seen passing was on 30 December at 22:26 (branch perf/205-surround-ask-1230). Not yet bisected. Commits on main between them that touch doors: 2d858b2bbe (side door's leaves turn away from the character), 145464c75a (one-stone door), 683837adb7 (a frame repeats less work). perf/317-renew-beside-1231, which rebuilds rooms beside the old ones, fails with the same two lines, so it neither causes nor cures it. Logs: storage/rented/results/probe-gate-main-1231-1231-084433-3772291/tests.

## Independent review 2027-01-01 · ce66b73303 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Gemini Neon
- day: 2027-01-01
- sha: ce66b73303
- verdict: land
- check: gate_unknown_beyond_smoke
- source: <storage>/topics/bugfixing-1230/reviews/review-375.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
