---
id: "FIX.2255"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "entrance_models_smoke passes the four places once it runs, and still fails a place with neither its model nor its outside"}
worker_size: "small"
landed: "39d918e594c5 2026-12-29"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2255 — Four places built as house kit outsides read as drawn nowhere in entrance_models_smoke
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

## Note 2026-12-29

The other half of FIX.2221 (Codex), which holds space:house-1396 and space:house-973. Here: space:a-large-foyer-3, space:entranceway-inside-a-farmhouse, space:shepherdess-home, space:wooden-foyer-home, from entrance_models_smoke on main 00cbffb4b0 after the nb10 bake. All four draw their kit outside; the test misjudged them (hand line with a kit outside, two meshes of one leaf counted as two leaves, a tree with no doorway of its own asked for one). Branch fix/places-without-house-1229.

## Note 2026-12-29, seen

entrance_models_smoke on fix/places-without-house-1229 @ 39d918e594: the four places pass; the smoke stays red only for house-1396 and house-973 (FIX.2221). Pictures storage/topics/house-kit-1228/pictures-four-homes.jpg: barn, farmhouse, shepherdess's home and hollow tree all stand drawn. Merged into integration/house-kit-bake-1229a.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
