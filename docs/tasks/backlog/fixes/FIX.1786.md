---
id: "FIX.1786"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"visual": "109697 from the map view"}
topic_plan: "self"
fast_check: "rock_held_cut_smoke"
deep_check: "wall_fade_cone_smoke"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/1787-rock-cut-leftovers-1226"
worktree: "mume3d-bf-1787"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1787", "branch": "fix/1787-rock-cut-leftovers-1226", "started": "2026-12-26T06:16:31Z"}
---

# FIX.1786 — A thin pale strip of cave rock hangs across the opened room 109697
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No strip of cave rock hangs across the opened room at 109697 in the map view; counted over the shell rooms.

Capture rooms: 109697, 111849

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

## Decisions and evidence

2026-12-26, from FIX.1708: a sliver of the cave shell (proven by tinting its shader), left when the camera cuts the rock away; it crosses the figure. Same before and after FIX.1708. Picture /home/aza/mume/storage/rented/results/fix-1708c-cut-with-the-rock-1226-1226-053429-2407030/pics/low_109697_225.png. 111849 at 228 has a small pale upright sliver on the far wall, not identified.
