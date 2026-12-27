---
id: "FIX.2017"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in a test and in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2017-ground-at-door-1227"
worktree: "mume3d-bf-2017"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2017", "branch": "fix/2017-ground-at-door-1227", "started": "2026-12-27T08:36:02Z"}
---

# FIX.2017 — A house front's door is half buried in the slope before it (98918 north)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The ground before a house front never covers its door's foot: 98918 north, and every front counted over the map.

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

## Evidence

Picture of main c7a5ea6b09: storage/topics/bugfixing-1224b/seen-main-c7a5/t1814-98918-0.png (brightened in zoom.png): the ground climbs across the round door from the right foot to over a third of its height on the left. The front is known to the layout since FIX.1814; the ground before it is not level. Count the fronts whose ground covers the door's foot.

## Cause

Not the ground: the ruined house of the same place covers 98918 past its middle, and a hut with the side door stands inside the house. 7 of 170 side doors stand like that (98918 n, 116167 s, 104517 w, 104714 w, 9578 n, 10343 e, 118849 n). Rule: such a door goes on the house's own wall. Findings: storage/topics/bugfixing-1224b/2017-findings.md.

## Trial of 27 Dec

Doors hung at the footprint's face were rejected on pictures (seen-2017-sheet.png): larger than the houses and free-standing. Kept: the house stands clear of the room before it (98918). The seven doors go to FIX.2036's seat rule.
