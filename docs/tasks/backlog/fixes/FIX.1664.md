---
id: "FIX.1664"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"scenario": "Each reading layer and data/door_reads.json equals its tool's output and each changed row fits the room words"}
topic_plan: "self"
fast_check: "a shipped-file-equals-tool-output test per layer"
deep_check: "bake and look at changed water, mist, climbs, skies"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1664-refix-1224"
worktree: "mume3d-refix-a"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-a", "branch": "fix/1664-refix-1224", "started": "2026-12-24T18:34:19Z"}
---

# FIX.1664 — Five reading layers are older than the readings they are made from (materials, water, mist, climbs, skies)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The materials, water, mist, climbs and skies layers and data/door_reads.json are what their own tools write from the stored readings; no row is edited by hand.
- Every changed row has been looked at against the room words.
- One test per layer (as FIX.1328's) fails when a shipped file differs from the tool's output.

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

Found by FIX.1634, 2026-12-24, on its branch @ 365a05bdcc. The shipped layers were written before the readings they read were stored again, so a plain run of each tool gives other rows: materials 52, water 205, mist 95, climbs 36; skies could not run on the rented machine (keep/readings-runs/proofreading/final/classes.json is missing there). Ten rooms per layer were judged by their words: mostly the plain run is right; open are mume:11589950, mume:10358174, mm:18157, mume:279151, mume:10036760 (shipped right) and mume:10962662 (quote in doubt). Water loses ten waterfall rows that a hand layer holds anyway. Wanted: each layer written again by its own tool after FIX.1634 has landed, every changed row looked at against the words, and one test per layer like FIX.1328's that the shipped file is what the tool gives. Changes what the bake draws, so it needs a bake. Also open: 46 stored door answers on exits the map gives no door flag: decide them, or let the check refuse them. Evidence: <storage>/topics/bugfixing-1223/b6-1634-findings.md, part B.

## Note 2026-12-24

Also here: data/door_reads.json keeps rows for the five ways FIX.1634 changed from door to passage (mm:113309 south, mume:15166429 west, mume:16608286 north, mume:5120948 west, mume:5978498 east); regenerate it with readings_exits.
