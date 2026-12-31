---
id: "FIX.2262"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "119134 shows a rubble slope and no rope; ways with a named rope or ladder unchanged"}
topic_plan: "self"
fast_check: "Python tests of the way pieces"
deep_check: "quick_gate --landing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/rock-climbs-0101"
worktree: "mume3d-bf-1983"
stage_note: "Brief o10-rock"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1983", "branch": "fix/rock-climbs-0101", "started": "2026-12-31T21:44:57Z"}
---

# FIX.2262 — Climbs over rock and rubble are drawn as a rope with slabs
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: a way up or down whose words name rock or rubble is drawn as a rock face with holds or a rubble slope; ropes, ladders and pitons the words name stay.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 119134 shows a pile of rubble one can climb, no rope.
- Every way whose words name rock or rubble is counted before and after; no way whose words name a rope, ladder or pitons changes.
- The user has seen the new pieces in the game's own pictures before they are laid over the map.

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

## What is wrong

The rope model (1079) is drawn for ways up and down in about 1050 rooms (upper bound; arrow-only ways not taken out): hole up 283, climb down 376, hole down 341, climb up 79. It also stands where the words name rock or rubble, for example 119134, 'a pile of rubble that rises up to the crack'; 68 such ways in 65 rooms were read as rock. Needed: a rubble slope and a rock face with worked holds. Reuse a ready model from keep/meshy first; no paid generation without the user's yes.
