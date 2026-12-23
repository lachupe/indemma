---
id: "FIX.1570"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A preloaded shader with a broken include fails the smoke headless and on each renderer; the clean tree passes"}
topic_plan: "self"
fast_check: "shader_compile_smoke"
deep_check: "landing gate"
landed: "3ec99db683af 2026-12-23"
implementers: ["efe231ba-d765-4ad5-a890-9e878cce294e", "fix-1570-1595", "session that landed 3ec99db683"]
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-24", "sha": "3ec99db683af", "verdict": "land", "check": ["shader_compile_smoke"], "source": "side-session-notes/local_740c2a91-71bb-43e3-b266-768dadc938c5/review-1570-landed.md", "landed": "3ec99db683af 2026-12-23", "topic": {}, "recorded_by": "efe231ba-d765-4ad5-a890-9e878cce294e"}
closed: "2026-12-24"
---

# FIX.1570 — shader_compile_smoke passes although a shader does not compile: shaders loaded with the scripts report their error before the test starts listening
## Goal and scope

Request: found by FEAT.626 on 2026-12-23 (section "Found" below).
Outcome: the smoke compiles a new Shader from the text of every file, so what a preload compiled earlier cannot hide an error. No game file changes.
Depends on: none
Constraints: facts row render.shader_files

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A shader under `src/` that does not compile makes `tests/shader_compile_smoke.gd` fail headless, on Forward+, on Mobile and on Compatibility, also when a script preloads it before the test runs.
- The unchanged tree passes in the same four runs.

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

## Found, 2026-12-23

Found by FEAT.626: with 'SHADER ERROR: Redefinition of base' and 'Shader compilation failed' for world_terrain_sampled.gdshader and world_terrain_sampled_lit.gdshader in the log, tests/shader_compile_smoke.gd printed ok, exit 0, on Forward+, Mobile and Compatibility. In the Forward+ log the errors come before the test's first own line: the shaders are compiled while the scripts load, before run() calls OS.add_logger, and asking for the RID later does not compile again. tests/run_all.sh has no search for these lines either. Wanted: a broken shader fails the smoke on every renderer and headless, whenever it was first loaded; proof with a deliberately broken include of a preloaded shader. The logs of feat/bree-ground-716 and of the current atlas branch were searched: no such line.

## Validation

Test only: shader_compile_smoke headless and @forward_plus, @mobile, @gl_compatibility; red on a broken include of a preloaded shader, green on the clean branch.

## Note 2026-12-24

Landed version checked by fix-1570-1595, whose own branch fix/1570-shader-test-1223 is dropped (same cure). On main 04aa0c590f with a redefinition of 'base' added to world_terrain_sampled_body.gdshaderinc (not committed) shader_compile_smoke fails headless, @forward_plus, @mobile and @gl_compatibility and names both shaders; each log has the error before the test's first line, the ticket's case. The test before 3ec99db683 says ok in all four on the same break. An #ifdef without #endif fails it headless too. Clean main 839bdf4484 passes all four on the rented machine: no broken shader there. Limits older than this fix: the headless run sees no GPU compile error, and the three drawn runs are capture tier, not in the landing gate.

## Independent review 2026-12-24 · 3ec99db683af · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-24
- sha: 3ec99db683af
- verdict: land
- check: shader_compile_smoke
- source: side-session-notes/local_740c2a91-71bb-43e3-b266-768dadc938c5/review-1570-landed.md
- recorded_by: efe231ba-d765-4ad5-a890-9e878cce294e
