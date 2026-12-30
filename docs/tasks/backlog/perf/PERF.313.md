---
id: "PERF.313"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "All 17 palette shaders drop by ~3000+ SIMD8 instructions on Mesa Intel compiler", "test": "shader_compile_smoke and variance_smoke pass with detail_kind snow and PBR behaviour preserved"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke, variance_smoke, test_shader_inputs, Mesa Intel SIMD8 measurement across all 17 palette shaders"
deep_check: "All three renderers (Forward+, Mobile, Compatibility) shader compile + Claude Fable independent review"
---

# PERF.313 — Bake palette surface_detail patterns offline into a Texture2DArray and gate foliage shaders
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
