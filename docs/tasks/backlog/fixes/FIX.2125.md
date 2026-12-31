---
id: "FIX.2125"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A one-step cave shell run refuses finished records"}
topic_plan: "self"
fast_check: "tests of the cave shell step"
deep_check: "landing gate"
track: "Bugfixing"
stage: "in-progress"
branch: "fix/store-finite-bake-1231"
worktree: "mume3d-bf-964"
stage_note: "D3: built on integration/bake-1231, for the bake after today's"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-964", "branch": "fix/store-finite-bake-1231", "started": "2026-12-31T08:49:00Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "66af742ec4", "verdict": "land", "check": ["test_cave_shell_rerun.py"], "source": "<storage>/topics/bugfixing-1230/review-345.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2125 — A one-step cave preview shows caves the bake never makes
## Goal and scope

Request: found on 27 Dec 2026 while checking FIX.2042; it nearly held up a bake that was sound.
Outcome: a one-step cave shell run either makes the same caves as the full bake or refuses to run.
Cause (corrected 2026-12-28, by reading; not run): the one-step command passes its ways store to records_source() as (None,) when --ways-store is missing (bake/cave_shell/step.py _run), so way_records.shell_input() returns None and the caves are made with no way records at all, silently. No committed tool or documented command seats the finished records twice; only a hand-written frame_inputs() call without `ways` would. Whether the missing records or such a call made the 3671 differing rooms and the holes at 119239 north, 119238 south, 60219, 8607 south, 60235 north is not proven.
Proposal: a one-step run without --ways-store refuses, unless no ways are asked for on purpose (the quick tiers of the bake use None); then a read-only --ways-from=STORE. Any change in bake/cave_shell/step.py or rooms.py marks steps 6c and 7k stale (rooms.py step 5 too), so it goes with a bake, not on its own.
Constraints: the preview never writes the real bake store. FIX.1068 fixed only the bake's own shell step.

## Acceptance

- A one-step cave shell run with no ways store stops with a message that says what is missing.
- With the walls-stage records it gives the shipped caves again, room for room, when the code is unchanged; a test holds it.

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

## Note 2026-12-31

W3, branch from main dd87acf460: still so by reading (bake/cave_shell/step.py _run passes (ways_store,) on, and rooms.records_source() takes (None,) as no records). Not built: the refusal can only live in step.py (or rooms.py), which the records of steps 6c and 7k hold by file sum, and W3 had no bake. It goes with a bake branch.

## Note 2026-12-31

Fixed on fix/store-finite-bake-1231 (66af742ec4), for the bake after 31 Dec, not landed. Tests and gate ran on the same commits on main; the branch itself still owes both.

## Independent review 2026-12-31 · 66af742ec4 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 66af742ec4
- verdict: land
- check: test_cave_shell_rerun.py
- source: <storage>/topics/bugfixing-1230/review-345.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
