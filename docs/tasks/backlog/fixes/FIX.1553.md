---
id: "FIX.1553"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"visual": "pictures of 7991 east show a whole wall and no open gate from the bakery, no prop in the wall"}
topic_plan: "self"
fast_check: "side piece tests"
deep_check: "gate and bake"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1553-doorway-shelf-1224"
worktree: "mume3d-refix-g"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-g", "branch": "fix/1553-doorway-shelf-1224", "started": "2026-12-24T18:06:33Z"}
---

# FIX.1553 — A bread shelf stands in the middle of the only doorway of The Bakery, Rivendell (7991): wall props in front of a drawn opening
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In a picture of The Bakery (7991) no wall prop stands in front of a doorway a player can see: the closed east side shows a whole wall.
- No prop stands inside that wall.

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

2026-12-23: the shelf (baked slot, east side) follows its own room's data: 7991:east is closed, no exit. The fault: 7990's west exit leads to 95771 in another space, its timber wall with an open gate stands on the same line, and 7991:east lends the line and draws no wall of its own, so the bakery shows an open gate into 7990. Seen in <storage>/perf/sonnet-1223/pics-210/after/bread_shelf.png and in edges.json.gz. Census of wall props in front of a drawn gate: at least 33 in 31 rooms, 28 of them on lent lines (SHELF-7991.md; only 7991 checked by hand). Rule, count of such gates and cure: <storage>/bake-review-1221/checks/morning/PORTAL-BEHIND.md, being read.

## Note 2026-12-23

2026-12-23: 42 closed sides in 39 rooms lend their whole line to a neighbour's side with a drawn opening (script; only 7991 checked piece by piece); 28 of those exits lead away; 7 have a wall prop in front; 17 in Rivendell. FIX.834 says the wall stays whole where its own face has no exit, ADR 0505 gives each stretch one owner. Cure proposed: the closed side lays its own wall about 0.85 into its room; steps 7s and later wake. Waits on the user's word. <storage>/bake-review-1221/checks/morning/PORTAL-BEHIND.md

## Note 2026-12-24

Capture rooms: 7991
