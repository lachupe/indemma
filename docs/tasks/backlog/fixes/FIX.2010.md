---
id: "FIX.2010"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a branch that spells a home folder in a test is refused by the landing gate; main passes"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_store_paths"
deep_check: "python3 -m unittest tests.test_store_paths tests.test_quick_gate_cache"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "590b073247cb 2026-12-27"
landed_work: "60b245105de8"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "590b073247cb", "verdict": "land", "check": ["test_gate_retest.py"], "remaining": "none that blocks; the scan after a real bake landing not seen yet", "source": "storage/topics/bugfixing-1224b/review-independent-60.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "590b073247cb 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2010 — test_store_paths red on main: a test spells a home folder
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- tests/test_store_paths.py passes: tests/test_quick_gate_cache.py spells no home folder, and its strace samples still test the same reading.
- The landing gate chooses test_store_paths for a branch that changes any committed file the test reads.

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

## Evidence

test_no_committed_file_spells_a_machine names tests/test_quick_gate_cache.py:396-397 (/home/someone in strace sample lines). Red on main 27155dae67. The landing gate does not choose test_store_paths for such a change, so it slipped in: cure both, the lines and the choice.

## Independent review 2026-12-27 · 590b073247cb · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 590b073247cb
- verdict: land
- check: test_gate_retest.py
- remaining: none that blocks; the scan after a real bake landing not seen yet
- source: storage/topics/bugfixing-1224b/review-independent-60.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
