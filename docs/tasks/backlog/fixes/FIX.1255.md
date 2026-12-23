---
id: "FIX.1255"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Archway at 5621 south stands in a proper side wall rather than floating alone"}
topic_plan: "self"
fast_check: "Focused archway-wall continuity rule test"
deep_check: "quick_gate --landing + bake + visual check"
landed: "4d292b79b130 2026-12-19"
requests: []
dropped_requests: ["FIX.1241"]
implementers: ["agy-ca702afd"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_never_a_lone_arch.py"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "4d292b79b130 2026-12-19", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1255 — An archway over a way out whose side has no wall pieces stands nowhere: lay the side's wall with the arch in it (5621 south)
## Goal and scope

Request: the user, 2026-12-18, about 5621 Dark Hallway's "a low arch at its end", verbatim: "Yeah, but thats archway with a wall, not without it." The Stabilize session put that arch over 5621's south way (FIX.1241, ADR 0427 Addition). FIX.1241's rule stands an arch only with wall course on both sides of its gap (side_frame.arch_stands()); the edge 5621:south|5622:north has no side pieces at all, so after FIX.1241 no arch stands there (review N3).
Outcome: an archway a room's words or a hand reading put over a way out comes with its wall: the side stage lays that side's wall (kit wall course on both sides of the way, the arch over the gap), one rule for every such side, never a free arch and never nothing.
Depends on: FIX.1241 (landed and baked); FEAT.633, FEAT.652 (the house kit's arch-in-wall piece, when ready).
Constraints: ADR 0427 and its Addition 2026-12-18.

Fact and owner: prop.arch (side_frame.arch_stands), the side stage's wall writer (`tools/facts.py who`).

## Acceptance

- 5621's south way stands under an arch set in a wall, seen from 5621 and from 5622.
- A rule test: a reading archway over a way out yields wall course on both sides of the gap and the arch; never a free arch.


Capture rooms: 5621

## Validation

<route with tools/task_index.py route>

## Decisions and evidence

Filed by the Stabilize session from the FIX.1241 review (<storage>/ticket-analysis-1216/review-1241.md), 2026-12-18.

## Handoff / resume

Updated: 2026-12-18 Europe
Next: a fixer, after FIX.1241's bake.

## Map-edit package 2026-12-21

For the verifier: MAPEDIT.1438, 5621 south. The user, 2026-12-11: "It is either an archweay in the WALL to the south as the doorway or it is gone". Later: "Still where it wass". Judge it together with FIX.1241.

Capture lines: `mapedit1438:5621:side:south`

## Request link 2026-12-22

its own request is the user's word of 2026-12-18 in a chat, without a camera; FIX.1241's request asks for another thing (no lone arch) (requests none. dropped FIX.1241, which held camera in room 5621 at 4864:1.69:509:172.3:-4.6)

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_never_a_lone_arch.py
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
