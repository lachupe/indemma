---
id: "FIX.1791"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the whole-map count of open strips is 0 or named"}
topic_plan: "self"
fast_check: "the closed-side count of FIX.1778"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1791 — Closed sides with an open strip that FIX.1778 leaves: under two one-way exit doors, on the higher side of four caves, and 15 sides above ground
## Goal and scope

Outcome: Closed sides that still show an open strip, left over from FIX.1778: caves 116602 S, 116613 N, 37887 W, 120176 E and W, 120177 N, the five known-open sunk sides and the 15 sides above ground.
Constraints: the cause is cured where it arises, for every place it affects; no room list, no hand row over a rule.

## Acceptance

- Each listed side is either closed over its whole width and height, or named with the words or rule that want it open.
- Two rooms with different heights: the higher side is closed as the lower one is.
- The whole-map count of such strips is 0 or every one left is named.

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

2026-12-26, from FIX.1778 (storage/topics/bugfixing-1224b/1778-findings.md, review-independent-1778.md): 116602 S and 116613 N stay open 4.4 wide from -4.6 to 0 under the one-way exit doors of the room above; the mirror fault on the higher side at 37887 W, 120176 E and W, 120177 N; 15 sides above ground of the same look, listed in the findings. None seen in the game yet. Look also at the two squashed pieces 96002 S (0.77) and rest:east/37325#0 (0.83) after the bake.

## Decisions and evidence

2026-12-26, also printed as known open by FIX.1778's T12: 37206 S, 37372 N, 60838 N, 9300 E (sunk sides), 38541 S. Above ground: 60230 W, 60233 E, 60832 N, 102808 S, 102817 E, 102819 N, 117080 N, 117092 N, 117611 N, 117617 W, 117618 W, 117690 N and E, 117716 S, 117725 E, 117726 E. None checked in the game.

## Decisions and evidence

Scope after the survey of 26 Dec: this ticket keeps cause C (a higher room's side given to a lower pair's wall that ends at the upper floor: 120176 E and W, 13 lone sides, 7 of them in Moria). 120177 N is an open terrace under the sky: no fault (Bugfixing, from the picture). 116602 S and 116613 N lie under a one-way exit door: 116602 S is filled by its stair; 116613 N still to be seen. Causes A and B and the raw earth faces: FIX.1906, FIX.1907, FIX.1908. Ten listed sides are closed.

## Decisions and evidence

Cause corrected (f11535441e): the upper rooms counted as the same storey as the rooms under them, so their walls were footed on the lower floor. Four rooms change storey (120176, 120177, 110119, 8035), 19 wall keys, no new verify failure. Side effect: rock banks on the roof terrace 120177; decided by Bugfixing: a built room standing over another room is not open country and gets no natural closure; natural rooms (112324) keep theirs. Open rest: 259 of 4485 roofed closed sides are partly bare by a count that reads high; grouped by kind in the findings, not each explained.

## Independent review 2026-12-26 · 615d2d3c7f75 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 615d2d3c7f75
- verdict: land
- check: test_rooms_stacked.py, test_side_compose.py, test_side_frames.py
- remaining: needs the bake (5 and 7 are woken too, their output must not change); 259 partly bare sides, causes A and B are FIX.1906 and FIX.1907, parapets FIX.1917
- source: storage/topics/bugfixing-1224b/review-independent-1791.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen after nb2 (2026-12-27)

Pictures of main afe17b05de in <storage>/bugfix-1226/landed-nb2, looked at by Bugfixing laptop. 116613 N is seen now and is NOT right: above the doorway a hole about as wide as the door and up to the picture's edge shows the dark masonry ceiling of the built room beyond (n116613.png). The rock over the door is missing there. Still open in this ticket.

## Not cured by the bake

Its 18 roof sides still carry rock, thicket or tuft in the release: the rule never sees a framed room. FIX.1917 cures the cause.

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
