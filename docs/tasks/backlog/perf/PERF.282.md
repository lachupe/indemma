---
id: "PERF.282"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
track: "Improvement"
verification: {"scenario": "Same candidates, order, confidence and decisions on identical recorded packets through both readers"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "position_sync_smoke"
deep_check: "recorded walk through both readers; cold and warm load time, peak and retained memory"
implementers: ["Improvement", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
landed: "f76a9d015044 2026-12-27"
landed_work: "ce16b5b18161"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.282 — Bake the position sync map and avoid the second full room JSON load
## Goal and scope

On 27 December the user asked “Write all 4 points (or how many?) into tickets and hand them over to the Improvements session.” The user clarified “Improvement, contact via board”. Assigned to Improvement on Arch. Coordinate with laptop performance before reusing or extending walk traces.

The user on 27 December asked “In general, investigate how we read and use room data, also for syncing. I hope we load and store it in memory with helper structure for fast search and access, both spatial as per server ID. Not for loops over full room data, no json parsing during runtime”.

Remove the second full-map JSON build, disk write, read and parse on the supported path. Prefer a shared immutable view of ordered room text and targets, or bake a versioned binary view if the native boundary needs one. Keep ID and spatial indexes available without scanning all records on movement. Coordinate the game writer and indemma-libs reader with laptop performance. Preserve body.sync_room in src/runtime/session/map_match.gd place and ADRs 0176, 0255 and 0473.

## Acceptance

- Verify the map, maze flags, normalization version and exit order before using an index. Exercise stale inputs and older cores.
- Preserve candidates, order, confidence and decisions for known, unknown and absent IDs, ambiguous names, darkness, random and hidden exits and teleports.
- Measure cold creation, warm load, first usable packet, peak and retained memory and movement tail latency. Confirm the new path avoids JSON and full room materialization at load.

## Validation

Run position_sync_smoke and compare identical recorded packets through both readers. Include missing and damaged files. Check compatibility against the actual packaged core revision.

## Decisions and evidence

SyncMap.Job creates the file on a worker and keys it by format and part of the seed hash. It also reads baked maze flags. Check whether these can change independently. FrontendSync loads the whole document even from a warm cache and builds native indexes. Ordinary movement uses indexes. See storage/topics/crowd-native-1227/prod/room-access.md on Arch.

## Handoff / resume

27 December 2026 CET. Audit at e741f3eda2. The user requested implementation by Improvement on Arch. First measure the current native reader on the same recorded inputs. No sync logic changed.

## Fuzzy name lookup size, Arch

Exact normalized buckets have median 1, p95 5, maximum 184. Across 15,883 synthetic one-byte misses the trigram fallback touched median 5,741 and p95 13,114 distinct room counters before filtering. Measure frequency and duration on recorded walks first. If hot, try per-sync reusable counters and reset only touched IDs, preserving ordering. Reproduce with storage/topics/crowd-native-1227/prod/name_fanout.py.

## Laptop trace prerequisites

Laptop performance confirms the current LinkThread._load_sync reports only success or failure. Add elapsed time around load_sync_map and count fuzzy queries inside the actually linked native core before relying on the next online trace. Laptop performance can read both. PERF.247 does not overlap the new room tile records.

## Improvement topic

Arch handover requested by the user on 27 December. Start with PERF.282 sync JSON and fuzzy lookup counts. The related work covers PERF.283 packed map startup, PERF.284 keyed room features, PERF.285 secret approaches, PERF.286 profile knowledge and PERF.287 row cache contention. Pick up each ticket through the board. Laptop Performance can read new trace counters. Performance neighbours retains PERF.238 prop demand and PERF.280 dressing.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
