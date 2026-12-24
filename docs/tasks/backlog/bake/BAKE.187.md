---
id: "BAKE.187"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.187 — A new bake module needs no line in bake/folders.json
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

## Note 2026-12-24

Request 2026-12-24, relayed by the Mapedits session, which reports the user's word 'Yes, ask Bake' (board d437f2415aae): the folder of a module under bake/ decides its step or library; bake/folders.json states only the exceptions, the order of the libraries, runner, imports with reasons, and data. After the bake of merge/next-bake-1224. Why: branches fail the landing gate only because a new file is not listed; Mapedits counted about 310 commits on the file since 2026-12-10. Known exceptions by Mapedits' comparison, to be verified: one bake/planes module listed under step rooms, the 'above' ones (2 in planes, bake/tools, bake/verification), the top-level files of bake/. Constraints: the import tests (rule 5.2) stay as they are; rule 5.1 in docs/contracts/bake-rules.md and test_every_bake_module_is_in_one_folder change to match. Acceptance: a new module in a folder passes without an edit to folders.json; every step key is the same before and after.
