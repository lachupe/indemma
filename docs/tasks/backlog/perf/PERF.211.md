---
id: "PERF.211"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.211 — Steps, ledges and boulders of a way draw calculated rock grain over their rock pictures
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

## Note 2026-12-23

2026-12-23, filed by the Shaders track from PERF.186's review (storage/topics/shaders-1221/186-review.md, finding 5; 186-notes.md). way_piece.gdshader (way_material.gd:62) lays rock or gravel pictures and DETAIL_ROCK together, the double grain that PERF.186 takes out of rock masses and cave walls. Left out there on purpose: this shader has a third branch (timber) that an else would also take out of surface_detail(), it has no measured number, and the user said that these pieces lack some texture, so the grain may be wanted here. Needs ns per pixel before and after and the user's look at one flight of steps and one ledge. After PERF.186 is accepted.

## Dependency taken from this record's own text, after PERF.186 is accepted (2026-12-25)

Depends on: PERF.186
