---
id: "BAKE.239"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "b8d84d807dac 2026-12-30"
implementers: ["ff77d8ed-d1ad-58d4-92e5-1f90847e2494"]
review: {"reviewer": "fresh-reviewer-1230", "model": "Claude Opus", "day": "2026-12-30", "sha": "a4b0bfa30a", "verdict": "land", "check": ["test_step_folders.py", "test_bake_recipe.py"], "source": "<storage>/bake-improve-1230/review/VERDICT-2.md", "landed": "b8d84d807dac 2026-12-30", "topic": {}, "recorded_by": "ff77d8ed-d1ad-58d4-92e5-1f90847e2494"}
closed: "2026-12-31"
---

# BAKE.239 — A bake refused before its first step is kept as an empty failed run, and the next resume starts from nothing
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

## Scope 2026-12-30

Request: the user, 2026-12-30: 'Reuse the last good bake when resuming. This run is computing again steps that had already succeeded.' and 'I THOUGHT WE DID THAT!'. Seen in package wide1230: at 03:57 bake/layout_py/found_fresh.py refused the bake before its first step. bake/release.sh finish() kept the folder all the same, with failed.json and no step, and wrote it into the package's bake-kept over the good run of 03:49. The resume of 04:01 continued that folder; bake/bake_store_driver.py begin() inherits the last good run only into an EMPTY folder, and failed.json made it not empty. Every step ran: 1200 s. Acceptance: (1) a bake refused before any step began keeps nothing and leaves the package's record as it was; a resumed real failed run keeps its failed.json, tag included; (2) begin() inherits into any run in which no step has begun; (3) after a good bake and a red gate, a resume with a fix asks only the preflight checks the fix concerns before the bake and owes the rest before the landing, as it does after a failed bake; (4) a test for each on a made-up run. No bake output changes.

## Independent review 2026-12-30 · a4b0bfa30a · fresh-reviewer-1230

- reviewer: fresh-reviewer-1230
- model: Claude Opus
- day: 2026-12-30
- sha: a4b0bfa30a
- verdict: land
- check: test_step_folders.py, test_bake_recipe.py
- source: <storage>/bake-improve-1230/review/VERDICT-2.md
- recorded_by: ff77d8ed-d1ad-58d4-92e5-1f90847e2494
