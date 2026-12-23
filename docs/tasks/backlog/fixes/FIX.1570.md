---
id: "FIX.1570"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1570 — shader_compile_smoke passes although a shader does not compile: shaders loaded with the scripts report their error before the test starts listening
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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
