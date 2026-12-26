---
id: "FIX.1892"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1892 — Five cave ways end in lit rock flush at the side: a built room far above or below shuts them by its footprint
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Note 2026-12-26

Left over from FIX.1796 (review 2026-12-26 assumes this ticket). At 60218, 37391, 116613, 123176 and 123174 a built room's footprint lies across the way, so cut_into() at its end (bake/cave_shell/field.py) makes the footprint rock and the wall stands flush at the side, with no end to darken. At 60218, 37391 and 116613 that room is 4.6 to 15.3 away in height, so it should not shut the way; 123176 and 123174: establish what stands there. Wanted: a built room shuts a way only where it stands at the way's height; count over the whole map, before and after; the map test in tests/test_cave_shell_shipped.py stops skipping these five. Details: storage/bugfix-1226/1796-review.md.
