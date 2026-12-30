---
id: "FIX.2382"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "A card with no place on screen closes when the camera moves"}
topic_plan: "self"
fast_check: "thing_card_smoke"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "595e56391ad3", "verdict": "land", "check": ["thing_card_smoke"], "source": "storage/topics/bugfixing-1230/review-300.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "fix/2380-small-faults-1230@595e56391a"
worktree: "mume3d-bf-2380"
stage_note: "ready for the coordinator, 0.6.1"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2380", "branch": "fix/2380-small-faults-1230@595e56391a", "started": "2026-12-30T08:19:25Z"}
---

# FIX.2382 — thing_card: no check that a card opened with the mark closes when its subject has no place on screen
## Goal and scope

Request: Hardening's review of 2026-12-30, item 3: the rule in stale() has no check.
Outcome: A check holds the rule that a card without a place on screen closes when the camera moves.

## Acceptance

- The new check is red when the rule is taken out and green with it.

## Validation

thing_card_smoke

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

## Found 2026-12-30

The rule is in stale() (6d42ecf1b6), but taking '_stood.has_area()' out keeps every smoke green. Add to thing_card_smoke: open by the mark on a thing with no drawn model or pile, turn the camera, expect it closed. Review: storage/tmp/hardening/review-1230-c.md, item 3.

## Independent review 2026-12-30 · 595e56391ad3 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 595e56391ad3
- verdict: land
- check: thing_card_smoke
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
