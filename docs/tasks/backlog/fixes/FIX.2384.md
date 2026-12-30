---
id: "FIX.2384"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No place of the form is left in src"}
topic_plan: "self"
fast_check: "repo check"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "c2c7dd5efc0d 2026-12-30"
landed_work: "26c881f1725a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "f95e739e3d01", "verdict": "land", "check": ["test_architecture_scan.py"], "source": "storage/topics/bugfixing-1224b/review-independent-182.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "c2c7dd5efc0d 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2384 — Six more places may put an untyped empty list into a typed one
## Goal and scope

Request: left over from FIX.2378, review 177 of 2026-12-30, by reading, not seen to fail. The form
`var x: Array[T] = something if condition else []` is a script error when the condition is false. In src/runtime: demo/demo_panel.gd:270,
hud/comms_drawer.gd:530, hud/skill_intel_window.gd:568 and 611, rooms/smial_model.gd:274, session/action_facts.gd:243, world/side_draw.gd:184.
Outcome: none of them can fail, and the form cannot come back.

## Acceptance

- Every place of the form in src is cured; a repo check finds the form and is red before the cure.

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

## Independent review 2026-12-30 · f95e739e3d01 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: f95e739e3d01
- verdict: land
- check: test_architecture_scan.py
- source: storage/topics/bugfixing-1224b/review-independent-182.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Review 182 (30 Dec): LAND. The scan sees only var declarations; a return of the same form in src/runtime/hud/key_presses.gd is not covered and not proven to fail. Taken into fix/bugfixing-nobake-1230d as c2c7dd5efc.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
