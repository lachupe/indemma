---
id: "PERF.315"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.315 — The surroundings of a town or cave vanish and are made whole again when a way out comes into sight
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

## Note 2026-12-31

2026-12-31, found on a walk through Bree, Fornost and Moria (probe/surround-parts-1231 e83b109bbc on dd87acf460, headless on the rented machine). InstanceSurround.key_of() holds the ways out in sight. Every new set of them cleared what was drawn at once and had the whole place made again on a worker: Fornost 0.37 s, Bree 1.0 s, Moria 1.8 s, of it the land 0.26, 0.6 and 1.4 to 1.6 s. The land is the same for every set: FrameLand.floors_of() leaves the way tiles out. In that walk Fornost's main storey had at least nine such sets. The headless run does this in the frame; the game with a window does it on a worker, so the player sees no freeze but, by reading the code, no rock and land round the place until it is ready. Not seen on the laptop yet. Its own step.surround frames of 2026-12-27 were at most 68 ms. Fix on perf/315-surround-ways-1231: what is drawn stands until the new one is there, one job at a time, and the land already made is used again.
