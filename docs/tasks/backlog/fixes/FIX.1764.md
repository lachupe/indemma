---
id: "FIX.1764"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "props_smoke passes for 9420 with the limit unchanged"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "a whole-map count of wall props in ways"
landed: "4e36e18bcb68 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "2f27e4f23e89", "verdict": "land", "check": ["hung_ways_smoke", "props_smoke"], "remaining": "test measures for itself again; merge on the joint branch; landing", "source": "storage/topics/bugfixing-1224b/review-independent-1764.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "4e36e18bcb68 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1764 — Torch of room 9420 (At a Checkpoint) hangs into the way through its side since nb2256
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- props_smoke is green: the torch of 9420 hangs at least the way's own gap from its middle.
- The cause is named (what nb2256 changed: the side, the gap or the torch's place), and the rule holds for every hung lamp of the map.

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

## Evidence, 26 Dec 2026

props_smoke is red on main 4b0e4589f3 (rented run probe-bugfixing-main-1226-1226-030119-1015497) and on fix/bugfixing-joint-1225g @ 10614854b5 with the same line: 'torch of room 9420 (At a Checkpoint) hangs clear of the way through its side: -2.17 along it, the gap 2.2 either way'. Not yet known whether it was green before nb2256; the gates before that package did not list it.

## Independent review 2026-12-26 · 2f27e4f23e89 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 2f27e4f23e89
- verdict: land
- check: hung_ways_smoke, props_smoke
- remaining: test measures for itself again; merge on the joint branch; landing
- source: storage/topics/bugfixing-1224b/review-independent-1764.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
