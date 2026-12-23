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
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "1402811f0a17", "verdict": "land", "check": ["place_envelope_smoke"], "source": "side-session-notes/local_740c2a91-71bb-43e3-b266-768dadc938c5/review-1570-1595.md", "topic": {}, "recorded_by": "efe231ba-d765-4ad5-a890-9e878cce294e"}
implementers: ["efe231ba-d765-4ad5-a890-9e878cce294e", "fix-1570-1595"]
stage: "handed-over"
branch: "fix/1595-envelope-work-1223@1402811f0a1735c59c6f0aace4c87d9c5851b251"
worktree: "fix-1570-1595-c03913"
stage_note: "PLEASE LAND sent"
assignment: {"session": "efe231ba-d765-4ad5-a890-9e878cce294e", "name": "fix-1570-1595", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1570-1595-c03913", "branch": "fix/1595-envelope-work-1223@1402811f0a1735c59c6f0aace4c87d9c5851b251", "started": "2026-12-23T21:30:22Z"}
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

## Note 2026-12-23

Cause: WindowHook.building() says false unless overridden and PlaceEnvelope never overrode it, so MapWindow.building() did not see envelopes still made on workers. Now it answers JobQueue.busy(place_envelope); a job of an earlier window does not count. On 1402811f0a1735c59c6f0aace4c87d9c5851b251: landing gate passed on arch (5 of 5 smokes, 9 Python modules), handover check ok; place_envelope_smoke, capture_console_smoke, architecture_smoke, scripts_compile_smoke pass on the rented machine; with only building() returning false place_envelope_smoke fails ('An envelope being made is work not done', 'and the window counts it'). instance_cache_smoke was run on the earlier commit 9339d76b36 only (same source, other test text): red with 11365 against 9860, the numbers main has; its cure is FIX.1581.

## Independent review 2026-12-23 · 1402811f0a17 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 1402811f0a17
- verdict: land
- check: place_envelope_smoke
- source: side-session-notes/local_740c2a91-71bb-43e3-b266-768dadc938c5/review-1570-1595.md
- recorded_by: efe231ba-d765-4ad5-a890-9e878cce294e
