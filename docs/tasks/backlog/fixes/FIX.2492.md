---
id: "FIX.2492"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The three named Python checks are green or rightly gone"}
topic_plan: "self"
fast_check: "the three modules"
deep_check: "quick_gate --landing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "fix/stale-tables-0101@c200a3c126"
worktree: "mume3d-bf-1784"
stage_note: "Wall tests on fix/stale-tables-0101; the two tables (change the picture, no bake step) on fix/doorway-sides-0101@66a778bd40. Lands whole only with both."
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/stale-tables-0101@c200a3c126", "started": "2026-12-31T23:06:31Z"}
---

# FIX.2492 — Three Python checks are red on main since bake1231b: the lid table, the tower table and a retired wall kit file
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: the three checks are green on main or gone with the thing they tested, and nothing on screen changes unasked.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- test_plain_lids and test_tower_bodies are green, the right value of each difference named with its cause.
- test_wall_inside_partner is green, or deleted because its kit is gone for good.
- It is said whether the tables wake a bake step.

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

Found 2026-12-31 in the wide Python tier of perf/wall-facts-1230 with main 7905a77fa8 merged; no words of the user. 1. test_plain_lids: data/house_kit/plain_lids.json is not what tools/house_lab/plain_lids.py writes today. 2. test_tower_bodies: data/house_kit/tower_bodies.json is not what its rule makes today (first difference: a colour, 948c7e stored against b4b1a9 made, tower at 208,-11,3). 3. test_wall_inside_partner: 11 errors, it opens assets/wallkits/mannish/wall-course.glb, which the kit no longer has. An outdated test is deleted, not repaired, if the old kits are gone for good. Proof that they are main's: of the files each module opens, that branch changes only bake/folders.json (a row for a new bake folder). Before writing the two tables again: say whether that wakes a bake step, and look at what changes on screen. Not among them: test_fornost_small (MAPEDIT.1829) and test_laid_ground (FEAT.733) are red by agreement. Logs: <storage>/bake-improve-1230/py212/.

## Note 2027-01-01

1 Jan 2027: the wall kit tests are on fix/client-bundle-0101 (c200a3c126). The lid and tower tables follow the laid map: they are written again once the shared bake has landed (it changes Fornost), not before: fix/doorway-sides-0101 @ 66a778bd40 shows how. Writing them wakes no bake step but changes the stone of seven Fornost towers and one Tharbad lid.
