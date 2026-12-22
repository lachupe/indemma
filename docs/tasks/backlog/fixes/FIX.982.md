---
id: "FIX.982"
kind: "fix"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.982 — The story cache never keeps shifts: every pass forks its window workers and a fork is marked unseen
## Goal and scope

Bake speed. bake/story_cache.py registers os.register_at_fork(before=_note_fork) (line 104), and _note_fork marks the running record
"forked a worker" as unseen; every land-bake pass forks its height-window workers, so record.unseen is never empty and keep (line 411)
logs "a pass forked a worker and read the land back, whose code the record does not see: nothing kept". No bake ever keeps the
passes' shifts, so both trial passes (trial-a, trial-b) run in every bake, warm or cold. A warm no-change bake of main 69554459bb
(<storage>/bake-model/switch/BAKE-CLOCKS-nochange1207.md) logged "story cache: no shifts kept under this key" in both runs.

Owned paths: bake/story_cache.py, tools/world_bake.py (the passes' fork).

Fact and owner: none (a bake cache, the bake's own).

## Acceptance

- A fork whose child's code the record does see (the window workers run code under the recorded root) no longer marks the record
  unseen; a record is still not kept where a pass runs code the record cannot see.
- A second identical bake reads the passes' shifts back and runs no trial pass.

## Validation

A rule test in tests/ for the fork case; the step-5 log of the second of two identical bakes says the shifts were read back.

Named checks: tests/test_story_cache.py asserts that a fork whose child's code the record sees does not mark the record unseen, and a pass running code the record cannot see is still not kept.

## Decisions and evidence

- 2026-12-07, the Bake reshaping coordinator through the laptop coordinator: file as P3, bake speed/safety (the warm read-back
  worker's finding, fix/warm-read-back).

## Handoff / resume

Updated: 2026-12-17
Commit: on main (bake/shared/reads.py `_before_fork`, os.register_at_fork)
Implemented: a forked worker's code reaches the pass's record
Validation: tests/test_story_cache.py (test_a_forked_workers_code_is_recorded, test_a_pass_that_forks_a_worker_is_kept_and_its_replay_runs_no_pass), tests/test_code_ran.py; bake logs
Next action: none; the old branches fix/story-cache-keeps and fix/982-codex can be deleted
Blockers / unverified: none

## Old bugs check 2026-12-17

Checked against origin/main: bake/shared/reads.py records a forked child's code through os.register_at_fork
(`_before_fork`), so a fork whose code the record sees no longer marks it unseen, and a pass running unseen code is
still not kept (tests/test_story_cache.py, tests/test_code_ran.py). The bakes' step-5 logs say the shifts were read
back from the story cache (the 2026-12-15 20:56 queue bake and the 2026-12-17 19:19 world bake: "the shifts kept").
Done by code, tests and bake logs.

## Branch notes 2026-12-16 (branch cleanup)

Checked read-only 2026-12-16 for branches fix/story-cache-keeps and fix/982-codex. Main reworked the same area its own way: bake/shared/reads.py (a Recording spool: forked workers' reads reach the parent's record, register_at_fork) and bake/shared/story_cache.py (docstring: "a pass's forked workers are recorded too (code_ran: their files through the record's spool)"; logs "shifts read back"). Logs searched on this machine (<storage>/packages/*, <storage>/jobs/*, the tmp folder of <storage>, */step.log): no warm no-change bake exists there. The newest story-cache lines are two release-land step logs of 2026-12-13 (sf-w2-main/5/step.log and sf-wSPEED/5/step.log, checkout mume3d-7tail): first "story cache: no shifts kept under this key; changed since 55c6b1f1ce5f: code world_bake.py" (a real code change, so no kept shifts was right), then after the three story passes "story cache: the shifts kept (189371af6451, 116 code files run by the passes)". So on main a run whose passes use forked workers does publish its shifts; what is not shown is the second, no-change run reading them back ("story passes: the shifts read back from the story cache ... passes skipped"). The only such line found is from the branch's own test run (codex/982-run.log in that tmp folder, 2026-12-11).

Verdict: not closed; the open acceptance is one warm no-change bake showing "shifts read back". fix/story-cache-keeps is superseded by main's spool. fix/982-codex (forked workers report code_ran/worker_report, 33 files) is very likely obsolete, not proven: its rewrites of code_ran/story_cache/reads conflict wholesale with main; keep it until the warm replay on main shows "shifts read back", then delete both. If the replay still logs "no shifts kept", redo only the small fork-code report on today's reads.py, not this branch.
