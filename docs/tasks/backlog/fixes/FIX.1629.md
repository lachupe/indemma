---
id: "FIX.1629"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"measurement": "No steps are planned into the rock at the five door pairs"}
topic_plan: "self"
fast_check: "tests.test_ground_ways"
deep_check: "whole-map way records before and after; pictures after the bake"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1629-cave-steps-1224"
worktree: "mume3d-refix-e"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-e", "branch": "fix/1629-cave-steps-1224", "started": "2026-12-24T18:14:52Z"}
---

# FIX.1629 — Five closed cave pairs behind doors keep steps planned into the rock (9361/9362, 109557/109560, 111384/111388, 115081/115088, 116036/116037)
## Goal and scope

Request: the independent review of FIX.1453 (2026-12-24): a door does not excuse steps planned into the rock; the five pairs behind doors get their own ticket.
Outcome: the five closed cave pairs behind doors climb at the shared side, or take a sloping side passage where the words name a slope.
Depends on: FIX.1453 (its branch holds the closed-pair rule)
Constraints: ADR 0506, docs/contracts/bake-rules.md

Fact and owner: ground ways (bake/ways/ground_placed.py, shell_ways.py; mirror tools/found_gd/ways/way_rules.gd)

## Acceptance

- The way records of 9361/9362, 109557/109560, 111384/111388, 115081/115088 and 116036/116037 hold no steps into the rock.
- Where the words name a slope (109557/109560), the pair takes a side passage, not a ladder.
- A hand line naming a kind that is no climb keeps its plain way.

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
