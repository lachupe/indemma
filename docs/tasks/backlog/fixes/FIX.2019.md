---
id: "FIX.2019"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and at the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2019-log-ruin-1227"
worktree: "mume3d-bf-1782"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1782", "branch": "fix/2019-log-ruin-1227", "started": "2026-12-27T08:13:44Z"}
---

# FIX.2019 — A ruined log house is built of stone inside with a whole plank ceiling, because its walls and roof are described only in the rooms outside (17292)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The inside of 17292 has log walls and a caved-in roof, as the words outside say.
- Insides that disagree with their outside room's words are counted over the map.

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

## Finding

Seen by Bugfixing on 2026-12-27 in main c7a5ea6b09 (storage/topics/bugfixing-1224b/seen-main-c7a5/t1893-17292-0.png); no words of the user. Inside the Anduin Lighthouse Tavern 17292 the walls are mossy broken stone and the ceiling is whole. The words outside its front: 'A rickety old large wooden house ... The walls, made up of fat logs, are covered in thick moss and lichens ... The roof ... most of it caved in long ago - and only the broadest balks stay at their place.' Its own words: 'tumbled beams and broken planks'. Wanted: a house's inside takes wall material and roof state from the words of its own house, also when only the outside room says them. Count over the map how many insides disagree with what their outside room says of the same house, before any rule. Related: FIX.1947, FIX.1956, FIX.2011 (roof state from a room's own words).

## Count and rule

About 20 insides are drawn in another material than their outside words say (12 outside wood, inside stone), 4 with a roof broken only outside. Rule: own words win and are cured first; else a read row with the outside room's exact quote. Roof states wait for FIX.1956. List: storage/topics/bugfixing-1224b/2019-findings.md.
