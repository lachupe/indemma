---
id: "PERF.329"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce TileStore instances/placements decode, GroundHeight.land_at_point sampling, and rain/blizzard CPU particle frame time with byte-identical native/GDScript twins and GDScript height rules kept intact"}
worker_size: "large"
topic_plan: "docs/plan/runtime-cpu-track.md"
fast_check: "tile_store_smoke, crowd_smoke, minimap_source_smoke, native_fallback_smoke, and vocab_parity_smoke"
deep_check: "Paired Bree and forest streaming + blizzard/rain frame CPU measurements with native twin parity verified byte-for-byte"
---

# PERF.329 — Move TileStore instances and placements to NativeBands (-O3 -flto), sample raw GroundHeight buffers in GDScript, and move WeatherView off CPUParticles3D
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
