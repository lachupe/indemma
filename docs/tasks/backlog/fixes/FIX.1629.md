---
id: "FIX.1629"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "No steps are planned into the rock at the five door pairs"}
topic_plan: "self"
fast_check: "tests.test_ground_ways"
deep_check: "whole-map way records before and after; pictures after the bake"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "31df85be2f", "verdict": "land", "check": ["test_ground_ways.py"], "source": "storage/topics/bugfixing-1224b/review-independent-1629.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1629 — Five closed cave pairs behind doors keep steps planned into the rock (9361/9362, 109557/109560, 111384/111388, 115081/115088, 116036/116037)
## Goal and scope

Request: the independent review of FIX.1453 (2026-12-24): a door does not excuse steps planned into the rock; the five pairs behind doors get their own ticket.
Outcome: the five closed cave pairs behind doors climb at the shared side, or take a sloping side passage where the words name a slope.
Depends on: FIX.1453 (its branch holds the closed-pair rule)
Constraints: ADR 0506, docs/contracts/bake-rules.md

Fact and owner: ground ways (bake/ways/ground_placed.py, shell_ways.py; mirror tools/found_gd/ways/way_rules.gd)

## Acceptance

- The way records of 9361/9362, 109557/109560, 111384/111388, 115081/115088 and 116036/116037 hold no steps into the rock.
- Where the words name a slope (109557/109560), the pair takes a side passage, not a ladder.
- A hand line naming a kind that is no climb keeps its plain way.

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

## Note 2026-12-24

Branch fix/1629-cave-steps-1224 @ 31df85be2f, pushed; it merges FIX.1453's unlanded branch (37b5b2a6d3), so land that first or together. Cause: closed_step() left door pairs out and floor_step() refuses doors, so the plain steps stayed in the rock. Change: door pairs climb at the side; a door pair whose way kind is a slope takes the sloping side passage behind the door, climb if its line is not clear (Python and GD mirror, facts row, ADR 0506, test cases). UNRUN: all tests, smoke, gate, bake, pictures (limits). Unverified: the kinds the five pairs derive (109557/109560 assumed slope), whether 109557's passage line is clear (else a ladder, against the acceptance), door leaf beside the passage or climb, a climbing word at 9361 and 115081. Not gated, no PLEASE LAND sent, no Fixes trailer.

## Independent review 2026-12-25 · 31df85be2f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 31df85be2f
- verdict: land
- check: test_ground_ways.py
- source: storage/topics/bugfixing-1224b/review-independent-1629.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
