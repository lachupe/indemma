---
id: "FIX.1845"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"test": "test_water_bake.py"}
topic_plan: "self"
fast_check: "tests/test_water_bake.py"
deep_check: "whole-map count of low banks before and after"
implementers: ["Bugfixing laptop", "a7ee910a-777f-44de-a4ca-93f747924e99"]
stage: "in-progress"
branch: "claude/fix-1845-1842-river-banks-fed486"
worktree: "fix-1845-1842-river-banks-fed486"
assignment: {"session": "a7ee910a-777f-44de-a4ca-93f747924e99", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1845-1842-river-banks-fed486", "branch": "claude/fix-1845-1842-river-banks-fed486", "started": "2026-12-26T11:11:18Z"}
---

# FIX.1845 — Plain 118814 lies 8 under the stream 118771 that shares its side
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A written rule says what counts as a low bank; the whole map is counted by it, before and after.
- The step that puts plain 118814 under stream 118771 is named and cured at its source.
- 110755 south, 16335 west and 8552 east are cured or their cause is named; 16454 north and 16464 east are settled either way.
- A rule test is red before and green after.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: test_water_bake.py.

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

## Findings from FIX.1789

Found 2026-12-26 by the laptop session on FIX.1789, from the kept bake. Water room 118771 (level 25.19) stands 7.7 over the ground north of it, plain 118814 (17.16, "by a stream"), with rapids to the west. The two share a side; bank_levels() refuses the drop because it is over BANK_DROP_MOST, so either the plain floor or the place of the fall is wrong. Cause of the floor NOT established. Done when: the step that sets it is named, and 118814 stands at its stream or the fall stands where the words put it. Table: laptop storage/bugfix-1226/1789-findings.md.

## Correction 2026-12-26

The review of FIX.1789 found more banks of this look. Faults: 110755 south (level 49.09, ground behind about 43.7-44.4, dry room 110746 at 44.84 directly south, whose words put it far above the river); 16335 west and 8552 east (first called by design, wrongly). To establish: 16454 north, 16464 east. The first count of 18 read only the centre line of a side and is NOT settled: a strip scan gives 38 sides. First step of this ticket: write the rule for what counts as a low bank, then count again; split off any group with another cause.
