---
id: "FIX.1595"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "fix-1570-1595"
verification: {"scenario": "The window counts as building until the envelope's queued job is taken up"}
topic_plan: "self"
fast_check: "place_envelope_smoke"
deep_check: "landing gate"
implementers: ["efe231ba-d765-4ad5-a890-9e878cce294e", "fix-1570-1595"]
stage: "in-progress"
branch: "fix/1595-envelope-work-1223"
worktree: "fix-1570-1595-c03913"
assignment: {"session": "efe231ba-d765-4ad5-a890-9e878cce294e", "name": "fix-1570-1595", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1570-1595-c03913", "branch": "fix/1595-envelope-work-1223", "started": "2026-12-23T20:14:51Z"}
---

# FIX.1595 — PlaceEnvelope has a job queue but never reports its work, so a place can count as drawn too early
## Goal and scope

Request: found 2026-12-23: "PlaceEnvelope has a job queue but never reports its work, so a place can count as drawn too early".
Outcome: PlaceEnvelope answers WindowHook.building() from its queue. Nothing drawn changes.
Depends on: none
Constraints: the WindowHook contract (src/runtime/world/window_hook.gd)

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- While PlaceEnvelope has a wanted job queued or not taken up, its `building()` and with it `MapWindow.building()` say true; after the job is taken up they say false.
- Jobs of an earlier window that were bumped do not count.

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
