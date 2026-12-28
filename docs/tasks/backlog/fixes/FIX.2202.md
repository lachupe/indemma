---
id: "FIX.2202"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the stat peek opened with active spells writes no warning and shows coloured timers"}
topic_plan: "self"
fast_check: "stat peek smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "55f069d69066", "verdict": "land", "check": ["stat_peek_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-118.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
stage: "baking"
branch: "fix/2202-timer-colour-1228"
worktree: "mume3d-bf-2017"
stage_note: "package nb9"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2017", "branch": "fix/2202-timer-colour-1228", "started": "2026-12-28T18:14:07Z"}
---

# FIX.2202 — The stat peek's spell timers warn in the console and lose their colour: labels have no style for 'effect gained'
## Goal and scope

Request: the user, 2026-12-28: "One more issue in console", with four times "WARNING: HudStyle.tint: no variation for effect_gained" from stat_peek.gd timer_label() (opening the peek and each new sheet).
Cause: HudStyle.tint() colours a label through UiTheme.LABEL_VARIATIONS, which has no entry for effect_gained (stat_peek.gd:158, since 50eb54b63b). The label stays plain; the lower timer block never gets the colour, the timers beside the effects get a fixed one that does not follow a change of theme.
Outcome: no warning, and the timers have their colour in every theme.

## Acceptance

- Opening the stat peek, with and without spells, writes no warning; the timers show the effect colour, and the warning colour in their last 30 seconds, also after a change of theme.
- A test fails when code gives HudStyle.text or tint a colour that labels cannot show; other places with the same gap are cured too.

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

## Independent review 2026-12-28 · 55f069d69066 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 55f069d69066
- verdict: land
- check: stat_peek_smoke
- source: storage/topics/bugfixing-1224b/review-independent-118.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
