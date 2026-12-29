---
id: "FIX.1814"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the whole-map count is 0 or named"}
topic_plan: "self"
fast_check: "the named tests"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1814 — 17 ways lead into a house whose front the layout does not know
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every way into a house that stands inside its cell has the house's front in the layout, counted on the whole map: 0 without one, or each left with its reason.
- (2026-12-26: 118122 S, 14431 E and 2482 E are rooms inside a house seen from inside, no fault. `inside` keeps its meaning; the front before the window is a fact of its own, because judging `inside` by the near face would move land and houses in 27 places.)
- 16946 E, 116167 S, 98918 N, 10341 W, 117421 E, 117664 E and 17760 N: a body walks to the door without going through the house.
- A Python test over the layout and the way rows (tests/test_way_window_clear.py) holds the rule; it is red on the old layout.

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

## Found 2026-12-26 (review of FIX.935)

FIX.935 lets 101 of 118 ways into a house end at the house's own front. 17 have no front recorded, so figures still walk to the cell's edge, behind the house; 7 of them are walled by their own model (16946 E, 116167 S, 98918 N, 10341 W, 117421 E, 117664 E, 17760 N).
Record `inside` is false for 12: 101771 E, 10341 W, 104711 E, 117336 W, 117421 E, 117664 E, 120878 W, 12216 S, 16946 E, 17760 N, 99313 N, 117943 S. Likely cause, read from code and not measured: bake/layout_py/layout_placement.py:1004 judges `inside` by the house's centre, not by its near edge. Print front_fit for the 12 first.
The other 5 differ: 116167 S has front_side 1 where the face needs 3; 118122 S, 14431 E, 2482 E and 98918 N have no space fronting there.
Read: storage/topics/bugfixing-1224b/review-independent-935.md (fourth look), 935-findings.md.

## Independent review 2026-12-26 · 66a919dc9993 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 66a919dc9993
- verdict: land
- check: house_door_point_smoke, test_way_window_clear.py
- remaining: needs the bake (layout step); then test_way_window_clear.py must run, not skip; look at ten houses; 7 faces keep a side door on purpose
- source: storage/topics/bugfixing-1224b/review-independent-1814.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
