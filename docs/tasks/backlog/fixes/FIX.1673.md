---
id: "FIX.1673"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "the ground under a web tunnel is named and drawn as its room says"}
topic_plan: "self"
fast_check: "landing gate"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
stage: "in-progress"
branch: "fix/1673-web-tunnel-ground-1224"
worktree: "mume3d-bf-1673"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1673", "branch": "fix/1673-web-tunnel-ground-1224", "started": "2026-12-24T20:26:10Z"}
---

# FIX.1673 — 107107 and 108048: blue-black stepped ground under the web tunnels
## Goal and scope

Request: seen in the pictures after the bake nb1233, 2026-12-24 (House kit); see Origin below.
Outcome: The ground under the web tunnels at 107107 and 108048 is no blue-black stepped void.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The cause at 107107 and 108048 is proven, and the other rooms with the same cause are counted.
- The ground there is drawn with the floor its room should have; the web floor the user said to keep stays as it is.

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

## Origin, 2026-12-24

Seen after the bake nb1233, w107107-play.png and w108048-play.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/. Cause unknown. Triage: storage/topics/feat-633/review-43/claude-1221/after-bake-triage-1224.md
