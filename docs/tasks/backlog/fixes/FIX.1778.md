---
id: "FIX.1778"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a closed side underground without a wall at the lower floor makes verify() fail"}
topic_plan: "self"
fast_check: "tests/test_edges_sides.py"
deep_check: "tests/test_side_compose.py"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1778 — 17 closed sides underground still have no wall at the lower room's floor, and the check of the side pieces passes them
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Each of the 17 named closed sides underground has its wall down to the lower room's floor, or a proven reason why not.
- `side_pieces.verify()` fails on a closed side whose wall misses the lower floor.
- A drop larger than one module leaves no open strip.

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

## Decisions and evidence

2026-12-26, left over from FIX.1754. 14 sides: rests() in bake/side_pieces/side_frames.py takes a wall that stands only on the higher floor as cover (116602 S, 21960 N, 3141 W, 34358 E and N, 34359 N, 34379 E, 34380 N, 34381 W, 37396 S, 37906 S, 37927 S, 38117 W, 38249 W). 2: the lower face is not built (37211 E, 37915 W). 1: 36317 W, drop 2.0 under the 3.0 step. Also: side_pieces.verify() passes a side without a wall at the lower floor, and a drop larger than the module's height leaves an open strip. 34381 east (FIX.1768) may belong here. Notes: storage/topics/bugfixing-1224b/1754-findings.md, review-independent-1754.md.

## Decisions and evidence

2026-12-26, worker's proof (storage/topics/bugfixing-1224b/1778-findings.md): really open are 7 sides: 34358 E and N, 34359 N, 34379 E, 34381 W, 116602 S, 37915 W; the other 10 are ways or already reach the floor. Cause: who owns a shared wall is decided without the floors (under(), untwinned(), plan()). Changing the ownership gives 58 doubled walls. Bugfixing decided: ownership stays, only the gap from the lower floor to the wall's foot is filled.

## Independent review 2026-12-26 · 823a6ffa660a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 823a6ffa660a
- verdict: hold
- check: test_side_frames.py
- remaining: test_look_ahead.py line 583; T12 measured on its own; tests
- source: storage/topics/bugfixing-1224b/review-independent-1778.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · a9b84aa4111e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: a9b84aa4111e
- verdict: land
- check: test_side_frames.py
- remaining: landing; bake 7s and followers; look at 34358 90 and 0, 116602 180, 37915 270, 96002
- source: storage/topics/bugfixing-1224b/review-independent-1778.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · accbe42919c3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: accbe42919c3
- verdict: land
- check: test_side_frames.py
- remaining: test_look_ahead on arch at the landing; pictures after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1778.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
