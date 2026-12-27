---
id: "FIX.1726"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "tools/facts.py check is red on a planted pattern that matches no file"}
topic_plan: "self"
fast_check: "test_fact_owners.py"
deep_check: "landing gate and the picture or count named in the verification"
landed: "c351e83bf5a1 2026-12-25"
landed_work: "3147217ec4eb"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "c351e83bf5", "verdict": "land", "check": ["test_fact_owners.py"], "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "c351e83bf5a1 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-27"
---

# FIX.1726 — About 40 path patterns in the facts registry match no file, nearly all tests/*: those halves of the rules guard nothing
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- tools/facts.py check is red on a planted pattern that matches no file.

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

Review of FIX.1723: tools/facts.py scans only bake, tools, src and native, so forbid rows whose paths name tests/* (way.height, face.cover, land.window and others) never match. Also: shader code set in a .gd string is caught only when the variable is called shader. Decide per row: scan tests too, or drop the pattern. Source: storage/topics/bugfixing-1224b/review-independent-1723.md

## Independent review 2026-12-25 · c351e83bf5a1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: c351e83bf5a1
- verdict: land
- check: test_fact_owners.py
- remaining: shader text with an escaped newline before shader_type is not caught
- source: storage/topics/bugfixing-1224b/review-independent-1726.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Acceptance, 2026-12-25

Every path pattern of docs/contracts/facts.json matches a file (0 dead of 52 before); a planted dead pattern makes tools/facts.py check and tests/test_fact_owners.py red; shader code set in a script is caught whatever the variable is called. Known gap: shader_type after an escaped newline, or built with a placeholder.

## Independent review 2026-12-27 · c351e83bf5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: c351e83bf5
- verdict: land
- check: test_fact_owners.py
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
