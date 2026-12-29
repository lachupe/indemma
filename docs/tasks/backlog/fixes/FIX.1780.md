---
id: "FIX.1780"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the four burned rooms draw no standing trunk"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "prop_footprint_smoke"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1780 — Four burned rooms keep standing trunks although their words only lay trees down (5862, 105938, 106527, 114296)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 5862, 105938, 106527 and 114296 draw no standing trunks; 106063 and 106284 keep theirs.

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

2026-12-26, from the review of FIX.1473 (storage/topics/bugfixing-1224b/review-independent-1473b.md): the row for burned forest is not filtered by the lying-tree rule. In 106063 and 106284 the words do name standing forest, so those two are right.

## Independent review 2026-12-26 · 393b447b98ed · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 393b447b98ed
- verdict: land
- check: test_desolation.py
- remaining: landing; bake (props, then 7c); look at 11741 106343 106600 17143 21229 and the four burned rooms
- source: storage/topics/bugfixing-1224b/review-independent-1779.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
