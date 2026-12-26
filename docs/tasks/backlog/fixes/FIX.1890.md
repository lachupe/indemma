---
id: "FIX.1890"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"scenario": "each closed water side over an empty cell has its ground at or over the water, or a reason from the words"}
topic_plan: "self"
fast_check: "python3 tests/test_empty_banks.py"
deep_check: "python3 tools/low_banks.py on the next kept bake"
implementers: ["Bugfixing laptop", "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0"]
stage: "in-progress"
branch: "claude/fix-1895-1890-water-course-fa5a6d"
worktree: "perf-outdoor-shaders-1226-8df02f"
assignment: {"session": "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-outdoor-shaders-1226-8df02f", "branch": "claude/fix-1895-1890-water-course-fa5a6d", "started": "2026-12-26T18:06:53Z"}
---

# FIX.1890 — Empty land beside a river stands under the water (closed sides over empty cells)
## Goal and scope

Request: split out of FIX.1845 on the lead session's word, 2026-12-26 (cause C of its count).
Outcome: land in an empty cell beside a river does not stand under the water, unless the words say so.
Cause as found: outside the mountain share nothing holds empty land up beside water (bake/mountain/field.py bank_floor()), and
bake/water/water_bake.py closed_side_banks() raises only within water_verdict.DROP_MOST. Which of the two stops 16335 west is not established.

Closed water sides found low over an empty cell on the kept bake (tools/low_banks.py), 36:
16335 W, 16454 N, 8197 S, 8196 S, 18518 E, 118771 E, 14635 W, 16463 E, 269 S, 7722 S, 16462 E, 262 S, 7704 W, 14707 E, 71268 E,
13695 N, 14721 W, 5566 N, 21855 W, 13781 W, 11218 S, 118439 W, 7606 W, 96426 N, 118832 E, 21854 W, 1058 N, 118440 W, 11894 W, 8554 N,
11148 N, 104666 S, 2187 N, 118438 W, 4808 S, 18495 E.
16464 east is left out: the user's own fall. 262 south is a side the FIX.1789 raise touched.

## Acceptance

- Each listed side has its bank at or over the water, or a named reason from the words; whole-map count before and after.
- A rule test is red before and green after.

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

## Look again after the next bake, 2026-12-26

262 south: the surface stage lowers its bank from 46.2 to 38.5 under water at 40.88 on the kept bake. That bake is older than FIX.1789, which raised 87 and 760 to 41.0 and closes the bank south of 262, so check it again on the next one before any work.
