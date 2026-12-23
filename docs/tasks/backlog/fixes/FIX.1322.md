---
id: "FIX.1322"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The smoke answers the same in any test order"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
landed: "c3b5b4afbe4b 2026-12-22"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "independent review agent of Laptop Stabilization", "model": "opus", "day": "2026-12-23", "sha": "49c26510f5a8", "verdict": "land", "check": ["test_shared_statics.py"], "source": "fresh read-only review 2026-12-23 on origin/main 4b883223d7; named test passes there and fails without the fix", "landed": "c3b5b4afbe4b 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1322 — way_records_smoke fails inside the verifier's fast tier and passes alone on the same head: the rules' mode of WayRules.rules_on() may be left on by another test
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- way_records_smoke gives the same answer in any order of tests in one shared runner process.
- The way rules' mode, shell_given and shell_rooms are put back between two tests by the runner's STATICS table.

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

## Evidence 2026-12-21

Seen in verify030rt on f8f05de054 (whole run otherwise green, 742 of 743): tests/way_records_smoke.gd:31 fails its check 'The game reads the records: the rules' mode is a bake step's alone' (WayRules.rules_on() true), 0 s in the fast tier. The coordinator (beecdb21, board 0f6d15de2f2a) ran it alone twice on the same head: green. Suspected, not proved: the static WayRules._rules in tools/found_gd/ways/way_rules.gd stays on from an earlier test in the same shared runner process. Acceptance: the smoke gives the same answer in any test order, and a test that turns the rules' mode on cannot leave it on. Not started; fast tier, no bake expected.

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NEEDS-TEST fix: c3b5b4afbe / e46acbcb44 (one line in tests/shared_runner.gd STATICS); check: tests/test_shared_statics.py (read only) why: that test only checks that listed statics exist; removing the new line would leave it green. Write: a test_shared_statics case that way_rules.gd's _rules, shell_given, shell_rooms are in STATICS (or a runner case running a rules-on test before way_records_smoke). not checked: any-order run.

## Independent review 2026-12-23 · 49c26510f5a8 · independent review agent of Laptop Stabilization

- reviewer: independent review agent of Laptop Stabilization
- model: opus
- day: 2026-12-23
- sha: 49c26510f5a8
- verdict: land
- check: test_shared_statics.py
- source: fresh read-only review 2026-12-23 on origin/main 4b883223d7; named test passes there and fails without the fix
- recorded_by: unregistered
