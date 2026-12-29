---
id: "FEAT.887"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "25437e49036c 2026-12-29"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FEAT.887 — A tower has a body: walls from the ground to its top room, crown or roof, so no tower room hangs in the air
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

## 29 December: built, in review

feat/tower-bodies-1229 @ a01d1f6e91: 37 of 101 towers get a body from ground to top, 7 have one, 39 have no upper storey in the laid map (5 of them hang: layout, FIX.2249), others with reasons in storage/topics/old-kits-1229/TOWER-BODY.md. No bake. Not seen yet.

## Refactor under the allowances

feat/tower-bodies-1229 @ 059ccc5af4 holds the see-through branch b6c4bc3320 and main 7faf72b0cd. The see-through helpers moved so that no file is over its allowance, and seven open tower tops lose the room ceiling. Not yet run in the engine; a fresh review is under way, then one engine run and one landing gate for both tickets.

## Second review

Findings mended, second look passed; engine run hk-towers2 ordered for towers and see-through (13 smokes, 31 views). Then one landing gate for both, no bake.

## Engine run

feat/tower-bodies-1229 @ 43161205ee with the see-through fix: 13 of 13 smokes, 31 pictures good (storage/topics/house-kit-1228/pictures-towers-2a.jpg and -2b.jpg). Tops 11450, 14035, 14351, 75960, 116130, 116945 have no ceiling now but keep indoor light (75960 a black sky), as on main: the bake says look_sky roofed. Landing gate hk-towers-gate ordered.

## Handed over

feat/tower-bodies-1229 @ 89a646a233: landing gate PASSED, PLEASE LAND sent to the coordinator, no bake. The indoor light on open tops is FIX.2261 (next house kit bake). tools/house_lab/tower_bodies.py makes the table again after the old kits land.

## Walls of the top rooms

dc672702f0: reviewed LAND (REVIEW-TOWER-WALLS.md), after two faults in 89a646a233 and 99caad2464 where rooms on 27 and more towers lost their own walls. Pictures hk-tower-walls2 and gate hk-tower-gate4 run. FIX.2247 must stay open after the landing, although 99caad2464 carries its trailer: tell the coordinator.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
