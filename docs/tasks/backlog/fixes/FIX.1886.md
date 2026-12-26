---
id: "FIX.1886"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "whole-map count before and after, red test first", "visual": "the capture rooms look right"}
topic_plan: "self"
fast_check: "the named tests"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/1770-ground-needles-1226"
worktree: "mume3d-bf-1770"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1770", "branch": "fix/1770-ground-needles-1226", "started": "2026-12-26T10:53:18Z"}
---

# FIX.1886 — A square block of earth stands along a house wall where the ground beside it is lower
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No block or ledge of bare earth stands beside a house wall where the open ground lies lower; the ground runs up to the wall as it lies.
- No gap or daylight under a house wall on a slope, and no floor of a house shows from outside through the ground.
- Counted over the whole map before and after (roofed rooms and mouth sockets).

Capture rooms: 11597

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

## Found 2026-12-26 (FIX.1775)

Tharbad's docks (11597): a brown earth block, one ground point (2 units) wide and 2.6 to 4.3 high, stands along the east house wall. Cause: under_floors in src/runtime/world/frame_land.gd raises all ground within 1.5 of a roofed room to the house's floor, then it drops. Way to a cure, not yet counted: raise only the points under the house's footprint and let the ring outside follow the open ground, with the wall's foot closed by the wall or its base course.
Pictures: storage/rented/results/fix-1770-ground-needles-1226-1226-112638-2658595/d_top.png and d_orb.png. Findings: storage/topics/bugfixing-1224b/1770-findings.md.
