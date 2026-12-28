---
id: "FIX.1740"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The figure walks through the drawn opening of 101335 east"}
topic_plan: "self"
fast_check: "walker smoke with an off-middle opening"
deep_check: "walk 101335 east after the bake of FIX.1719"
track: "Bugfixing"
landed: "6a24060722f4 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "4aa81ade6cd9", "verdict": "land", "check": ["way_models_walk_smoke", "knob_seat_smoke"], "remaining": "lands with its bake; fronts left alone are FIX.1748 and FIX.1749", "source": "storage/topics/bugfixing-1224b/review-independent-1740b.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "6a24060722f4 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1740 — The figure walks out through a side's old middle, not through its drawn opening: walker, far ways and model footing still ask the cell's middle
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Walking out of 101335 east, the figure passes through the drawn opening.
- No caller of the cell middle is left where a baked way window exists.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Origin, 2026-12-25

Left over from FIX.1719 (way windows stood off their drawn openings), found by its worker, not asked for by the user. src/runtime/app/walker.gd (147, 463, 464), src/runtime/features/far_ways.gd:210 and src/runtime/world/model_footing.gd (119, 536) use RectIndex.door_local, the middle of one cell of the side; in large rooms the opening is elsewhere (101335 east about 41 units off). They should read the baked way window. Also: 113436 east and 37909 south, where the entrance row and the way window disagree. Follows FIX.1719's bake.

## Capture

Capture rooms: 101335

## Second cause to expect after nb1300 (2026-12-25)

main since nb1300 (FIX.1417, way.framed_side, bake/edges/edge_pieces.py:framed_sides) walks a framed way at the middle of the side, 'where the frame stands'. FIX.1719 (fix/bugfixing-joint-1225d) moves a way's opening to the middle of the stretch the two rooms share, so for a framed way whose rooms share only part of a side the frame no longer stands at the side's middle. The walk should take way.window_at there. Read from code, not measured.

## Independent review 2026-12-25 · f75cd7288906 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: f75cd7288906
- verdict: land
- check: far_ways_smoke
- remaining: small entrance models still stand at the side's middle: being counted
- source: storage/topics/bugfixing-1224b/review-independent-1740.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 5211388e6403 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 5211388e6403
- verdict: land
- check: way_models_walk_smoke, knob_seat_smoke
- remaining: lands with its bake; fronts placed by footprint left to a new ticket
- source: storage/topics/bugfixing-1224b/review-independent-1740b.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 4aa81ade6cd9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4aa81ade6cd9
- verdict: land
- check: way_models_walk_smoke, knob_seat_smoke
- remaining: lands with its bake; fronts left alone are FIX.1748 and FIX.1749
- source: storage/topics/bugfixing-1224b/review-independent-1740b.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
