---
id: "FIX.1417"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At each of the 31 ways the frame stands on the path that leads through it, up to 8 m closer than today"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "A rule test: the shift of a crossing between two frames is measured in one frame"
deep_check: "Replay all ways: only ways between frames move; the five hand-set portals stay"
---

# FIX.1417 — 31 framed ways stand well off their path: crossing_shift() ignores the frames of the two rooms
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `crossing_shift()` measures both rooms in one frame, so a way between two frames stands on its path.
- Exits on sides that do not face each other are settled by a stated rule, not left up to 8 m off.
- The five portals set by hand stay where they are.

List and causes: `<storage>/topics/feat-633/review-43/claude-1221/review-goal1-r2.md`, point 5 of the third pass, 22 December 2026.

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
