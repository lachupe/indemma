---
id: "FIX.2314"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "routes of the 126 ends start on the drawn steps"}
topic_plan: "self"
fast_check: "a route test red before the cure"
deep_check: "landing gate and the bake"
---

# FIX.2314 — On long and very short stairs the figure walks beside the steps or through the far floor
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P3L-1, storage/topics/house-kit-proofread-1229/findings.md); read again in the code by the Bugfixing session.
Outcome: WayShape.route() follows the height the way was baked with (reach_of), as hatch() and the drawn steps do.
Depends on: none
Constraints: src/shared/map/way_shape.gd is a bake input: goes with a bake. The Python twin, if there is one, changes alike.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Of the 126 drawn ends whose reach differs from one storey by more than 0.5 m, every route starts on the drawn steps (102599 up, 1803 up; red before).
- None of the 12 flights shorter than 2.3 m starts past the far floor (101155 down, 116347 up, 4981 down; red before).
- Routes of ordinary flights stay as they are.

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
