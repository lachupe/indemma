---
id: "PERF.284"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
track: "Improvement"
verification: {"measurement": "Compare baseline and candidate on the same recorded inputs, preserving room and discovery results"}
topic_plan: "docs/plan/performance-track.md"
---

# PERF.284 — Load static room features through a keyed binary table without runtime JSON
## Goal and scope

On 27 December the user asked “Write all 4 points (or how many?) into tickets and hand them over to the Improvements session.” The user clarified “Improvement, contact via board”. Assigned to Improvement on Arch. Coordinate with laptop performance before reusing or extending walk traces.

FeatureLayer.of parses the entire static features.json.gz on first use. There are 12,726 keys and 20,376 entries. The earlier PERF.169 memory trial still parsed the JSON before packing.

## Acceptance

Bake an indexed export and read only requested rows. Keep original portable keys, empty rows, lineage, filters and overrides. Keep the bake input independent of the export. Compare plain and compressed rows with bounded caching.

## Validation

Run feature_dressing_smoke and room_tiles_smoke. Compare all keys, misses and changed overlays with the original reader. Record launch and first-use latency, retained memory, misses and added bytes.

## Decisions and evidence

Arch audit at e741f3eda2. See storage/topics/crowd-native-1227/prod/featureindex.md. Estimated payloads are 4.37 MiB compressed and 10.31 MiB plain. The historical 97.1 MiB attribution is not a saving.

## Handoff / resume

Requested for Improvement on Arch, 27 December 2026 CET. First capture the baseline on the same input. No implementation or measured gain yet.

## Improvement topic

Arch handover requested by the user on 27 December. Start with PERF.282 sync JSON and fuzzy lookup counts. The related work covers PERF.283 packed map startup, PERF.284 keyed room features, PERF.285 secret approaches, PERF.286 profile knowledge and PERF.287 row cache contention. Pick up each ticket through the board. Laptop Performance can read new trace counters. Performance neighbours retains PERF.238 prop demand and PERF.280 dressing.
