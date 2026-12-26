---
id: "PERF.115"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance tour and memory"
verification: {"measurement": "All requested legs match actual rooms, measured stay meets requested duration and walk FPS uses only walk frames and elapsed walk time"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Synthetic room references, route durations, and walking vs settling frame cases, tests/test_perf_tour.py"
deep_check: "Offscreen single leg compared with later leg, confirm actual start and elapsed stay, including failure on missing room"
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "826ccb57-9ae1-437a-8bb9-1a08b90892bd", "Performance tour", "Performance tour and memory"]
stage: "in-progress"
branch: "perf/115-tour-evidence-1226"
worktree: "perf-tour-memory-1226-21a8ed"
stage_note: "taken over from Codex by the laptop Performance session"
assignment: {"session": "826ccb57-9ae1-437a-8bb9-1a08b90892bd", "name": "Performance tour and memory", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-tour-memory-1226-21a8ed", "branch": "perf/115-tour-evidence-1226", "started": "2026-12-26T19:34:27Z"}
---

# PERF.115 — Verify the actual spawn before timing a tour leg with a local room ID
## Goal and scope

The user, 2026-12-15

> Well, use a quiet moment to run the test on arch

The PERF.1 load tour must open the requested room even when a leg becomes the first one through
--legs. Record the room actually opened alongside the requested route. Keep the existing meaning
of local and server references outside this test.

Fact and owner: room.key, src/shared/map/map_catalogue.gd:stable_key. Use the existing RoomKey
and navigator resolution in the tour. No new room identity.

## Acceptance

- First-leg startup and later relocation reach the same room from the same route entry.
- Test distinct local and server rooms with the same numeric spelling, an explicit server
  reference, a local reference and a missing room. A fallback spawn cannot count as success.
- A mismatch fails visibly before a timing row can enter the results table.

## Validation

Exercise the route reader with synthetic IDs, then run tools/perf_tour.sh off screen with a
single selected leg and compare the actual start to the equivalent later leg. Run quick_gate.

## Decisions and evidence

On 2133fd5f96, east_of_bree alone supplied 117089 to long_frames_probe.load_world.
Navigator.resolve_reference treats bare numbers as server IDs. Startup falls back when unresolved.
The run opened the Dwarven Halls. The tour later checks catalogue membership as a local ID
and skips relocation on its first leg. This can label measurements with a place never loaded.
The run was discarded. See <storage>/perf/tour/runs/2026-12-15-0225-arch15-cold-archalpha-balanced-gpu/
and the isolated local-reference route in <storage>/perf/bree-arch-1215/bree.json.

## Handoff / resume

Updated: 2026-12-15 (Europe/Berlin)
Commit: perf/bree-arch-dec15
Implemented: recorded the reproduction. No production code change.
Validation: the original tour log shows the unexpected starting location.
Next action: unify first and later leg resolution in the tour and verify the actual start.
Blockers / unverified: old first-leg measurements need their start location checked before reuse.

## Tour evidence, 2026-12-26

The user in Performance: “Go on with the 4”. Measurement reliability includes room, duration and sample window. The first laptop tour skipped Bree and the second measured much less than the requested 60 s. See <storage>/topics/performance-laptop-1226/tour-analysis.md. Verify per-leg stay overrides with global fallback, report actual stay and starting room, reject missing legs, count only walking frames for walk FPS, keep proof routes and overall percentiles intact. Preserve evidence of scenery filling during the stay.

## Reliability and walking evidence, 2026-12-26

perf/115-tour-evidence-1226 @ eed699b896. Checks the requested room and actual room, refuses incomplete measurements, separates walking from settling and times route, move and synthetic output. 109 Python checks including 62 tour checks passed. Reviews in <storage>/topics/performance-laptop-1226/review115.md and changes-review.md. Next: headless collision 2621 vs mume:2621, repeated local, stay duration, overrun and missing room. No laptop repeat yet.
