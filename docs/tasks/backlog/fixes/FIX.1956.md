---
id: "FIX.1956"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A holed or half gone roof shows the sky inside"}
topic_plan: "self"
fast_check: "roofless_ceiling_smoke"
deep_check: "views before and after"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/1956-part-roofs-1227"
worktree: "mume3d-bf-1782"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1782", "branch": "fix/1956-part-roofs-1227", "started": "2026-12-27T03:02:40Z"}
---

# FIX.1956 — Seen from inside, a roof with holes or half gone still has a whole ceiling (23 rooms)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A room whose words say its roof is holed or half gone shows the sky through it, from inside; a room with a whole roof keeps its ceiling.
- The 23 rooms are read one by one: holed, half gone, or whole after all; the rule asks the roof's state, no room list.
- Light and shade agree with what is drawn.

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

## Origin, 2026-12-26

Rest of FIX.1947 (1947-findings.md has the ids: 14 holed, 9 half). The cuts of the house roofs are outside geometry only (tools/house_lab/broken_roof.py). 106417 is FIX.1670 of another session. A new look: show the user a picture before landing.
