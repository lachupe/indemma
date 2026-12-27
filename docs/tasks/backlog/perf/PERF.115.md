---
id: "PERF.115"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance"
verification: {"measurement": "All requested legs match actual rooms, measured stay meets requested duration and walk FPS uses only walk frames and elapsed walk time"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Synthetic room references, route durations, and walking vs settling frame cases, tests/test_perf_tour.py"
deep_check: "Offscreen single leg compared with later leg, confirm actual start and elapsed stay, including failure on missing room"
review: {"reviewer": "Independent review 115-169", "model": "claude-opus-5-6", "day": "2026-12-26", "sha": "8af3d2595de5", "verdict": "land", "check": ["test_perf_tour.py"], "measured": "Default tour through perf_tour.sh exit 0: 3 road legs, 275 steps, 3001 walking frames in 68.78 s = 43.6 walking_fps; altered logs refused", "remaining": "old walk_fps baselines need re-measuring as walking_fps", "source": "<storage>/topics/performance-check-1226/review-115-169.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "826ccb57-9ae1-437a-8bb9-1a08b90892bd", "Performance", "Performance tour", "Performance tour and memory", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"]
stage: "handed-over"
branch: "perf/115-tour-evidence-1226@d77f374b80"
worktree: "mume3d"
stage_note: "Ruff fixed; gate and review passed; no bake."
assignment: {"session": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "name": "Performance", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "perf/115-tour-evidence-1226@d77f374b80", "started": "2026-12-26T21:54:59Z"}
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

## Measured 2026-12-26

perf/115-tour-evidence-1226 @ fe08014d4f (eed699b896 plus origin/main 28ba318a07, no code change since the review). Headless on arch with tools/perf_tour.gd: startup leg 2621 and later local:2621 both open room 2621; mume:2621 opens local 114074; a 60 s stay measured 60.000761 s (leg override over the global 1 s); a 20-step walk has 916 walk frames over 5.002 s and still legs have none; a one-step overrun keeps its walking frame (1 frame, 0.031 s). A missing room as first leg (startup fell back to room 1) and as later leg ends with TOUR_FAIL, exit 1, and perf_tour.py add publishes no table. 62 tour tests and the landing gate pass, handover_check ok. Not run: tools/perf_tour.sh end to end (it refuses while a package job runs), a GPU run, a laptop tour; arch was loaded, so the timings are no baseline. Logs: <storage>/topics/performance-check-1226/tm on arch.

## Independent review 2026-12-26 · fe08014d4f7c · Independent review 115-169

- reviewer: Independent review 115-169
- model: claude-opus-5-6
- day: 2026-12-26
- sha: fe08014d4f7c
- verdict: land
- check: test_perf_tour.py
- measured: headless on arch: 60.000761 s stay of 60 asked; 916 walking frames in 5.002 s = 183.1 FPS, still legs 0; 2621 opens the same room as first and later leg; missing room first or later gives no total
- remaining: one tools/perf_tour.sh run end to end including a road leg with a destination; walk_fps of older table rows counted settling frames, so re-measure the before
- source: <storage>/topics/performance-check-1226/review-115-169.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Shell run 2026-12-26

tools/perf_tour.sh --mode=headless ran end to end on arch at fe08014d4f: two walking legs (shire, east_of_bree, --cold) exit 0 and add 3 rows to the table (discarded after, not a baseline); with a temporary missing-room leg added to tools/perf_tour.json it ends with TOUR_FAIL, exit 1, and adds no row. The checkout was restored. Still not run: a GPU run and a laptop tour.

## Review findings fixed 2026-12-26

perf/115-tour-evidence-1226 @ 8af3d2595d (review of fe08014d4f: review-115-169.md). The walking rate is a new column walking_fps; compare refuses to set it against the old walk_fps (the old table rows are untouched). check and add hold the plan against the tour file and --legs and check the stay rate and total; a road leg reports its end room and must end in its 'to' room. Column list and flags restored, --display=window needs the user's yes. 66 tour tests (the reviewer's three altered logs among them). Default headless tour end to end on arch through tools/perf_tour.sh: exit 0, 4 rows (discarded, not a baseline), three road legs of 123, 61 and 91 steps ending in 5549, 15932, 115460; copies of its log with a shortened plan, lost stay frames, a wrong total stay or a wrong end room are refused. Landing gate and handover_check pass. Changed since the review, not re-reviewed. Not run: GPU run, laptop tour, --every-place.

## Independent review 2026-12-26 · 8af3d2595de5 · Independent review 115-169

- reviewer: Independent review 115-169
- model: claude-opus-5-6
- day: 2026-12-26
- sha: 8af3d2595de5
- verdict: land
- check: test_perf_tour.py
- measured: Default tour through perf_tour.sh exit 0: 3 road legs, 275 steps, 3001 walking frames in 68.78 s = 43.6 walking_fps; altered logs refused
- remaining: old walk_fps baselines need re-measuring as walking_fps
- source: <storage>/topics/performance-check-1226/review-115-169.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-27

Landed on main in 27155dae67 (2026-12-27 05:14), no bake. The commits carry no Fixes trailer because the ticket stays open for the rest of its work, so the stage still reads handed-over.

## Audit against git 2026-12-27

Checked against git: d77f374b80 (perf/115-tour-evidence-1226) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Performance, who can pick it up again for what is left. Its last stage note was: Ruff fixed; gate and review passed; no bake.
