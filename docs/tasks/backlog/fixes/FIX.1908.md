---
id: "FIX.1908"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "every closed side of a built room shows its own wall, counted over the map; caves keep rock"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures after the bake"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "75feaebab40a", "verdict": "land", "check": ["test_side_kits.py"], "remaining": "after the bake: 60230 W, 60233 E, 60832 N, 37206 S, 60217 S, 102844 N from inside", "source": "storage/topics/bugfixing-1224b/review-independent-41.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601"
worktree: "mume3d-bf-1770"
stage_note: "joint branch, needs bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1770", "branch": "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601", "started": "2026-12-27T01:36:54Z"}
---

# FIX.1908 — Built stone rooms closed by a raw brown earth or rock face from floor to ceiling (60230 west, 60233 east, 60832 north, 37206 south)
## Goal and scope

Outcome: see the title and the evidence below.
Constraints: cured at the cause, for every place it affects; no room list; closed comes from the exits only.

## Acceptance

- The named sides of built rooms show the room's own wall, not a cut of earth or rock.
- The map is asked for every built room closed this way; caves keep their rock.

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

## Decisions and evidence

Seen on FIX.1791's pictures (storage/topics/bugfixing-1224b/1791-findings.md): the side is closed, but by the ground's cut face instead of the room's own wall. 38541 south (rough cave rock) and 116602's south exit to 96943 look alike. Cause not looked for yet; first ask who decides that a built room's closed side gets no kit wall.

## Independent review 2026-12-27 · 75feaebab40a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 75feaebab40a
- verdict: land
- check: test_side_kits.py
- remaining: after the bake: 60230 W, 60233 E, 60832 N, 37206 S, 60217 S, 102844 N from inside
- source: storage/topics/bugfixing-1224b/review-independent-41.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
