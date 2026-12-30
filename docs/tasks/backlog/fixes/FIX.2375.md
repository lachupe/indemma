---
id: "FIX.2375"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The acceptance's click or press acts at once on what the player aimed at"}
topic_plan: "self"
fast_check: "click_views_smoke"
deep_check: "landing gate"
track: "Bugfixing"
stage: "in-progress"
branch: "fix/2375-clicks-1230"
worktree: "mume3d-bf-2375"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2375", "branch": "fix/2375-clicks-1230", "started": "2026-12-30T04:28:29Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "7e7eb58ff715", "verdict": "land", "check": ["click_views_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-181.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.2375 — Clicking picks a figure in front of a nearer thing: no depth order between figures and things
## Goal and scope

Request: a session, 2026-12-30, from reading the code and a test (details in the notes below).
Outcome: a click takes the thing under the pointer; a figure near the pointer wins only when no nearer thing is hit.

## Acceptance

- At the default third person zoom a click on a sword beside an orc takes the sword, a click on the orc takes the orc; a check red before.
- A small or far figure stays as easy to hit as today where nothing else is hit.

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

## Found 2026-12-30

CommandRunner.object_at() asks figures before loot and compares no depth.

## Seen 2026-12-30

click_views_smoke at the default third person zoom: a sword lying beside the orc is picked as the orc, because FigurePick.score() accepts anything within 42 pixels (reach) of the figure. A thing hit exactly should win over a figure that is only near. The smoke now clicks from zoom 14, so this case is not covered until it is fixed.

## Independent review 2026-12-30 · be2a0782b942 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: be2a0782b942
- verdict: hold
- check: loot_dialog_smoke
- source: storage/topics/bugfixing-1224b/review-independent-179.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-30 · 7e7eb58ff715 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 7e7eb58ff715
- verdict: land
- check: click_views_smoke
- source: storage/topics/bugfixing-1224b/review-independent-181.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
