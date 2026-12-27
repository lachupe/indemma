---
id: "FIX.2043"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2043-bridge-arms-1227"
worktree: "mume3d-bf-2035"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2035", "branch": "fix/2043-bridge-arms-1227", "started": "2026-12-27T11:13:26Z"}
---

# FIX.2043 — The arm of a crossing bridge runs to the room's edge and sticks through a kit wall where no way leads (116587 west)
## Goal and scope

Request: split from FIX.1937 (116587 west: "the end of the bridge sticks through it").
Outcome: build_bridge_cross() and DeckShape.turned() give a crossing the room's own length on both axes and ask neither walls nor ways. 27 rooms have a crossing; 20 arms end at a side with kit pieces, 6 of them where no way leads: 112622 north, east, south; 113368 west, north, south (by data only, not seen). Findings: storage/topics/bugfixing-1224b/1937-findings.md, section 2.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No arm of a bridge ends in or behind a wall where no way leads; counted over the 27 rooms.
- An arm that carries a way still reaches it.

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
