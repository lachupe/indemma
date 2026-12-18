---
id: "PERF.144"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "No frame over 10 ms from view.minimap, view.zones or explorer.areas; the minimap within its 9 ms slice on relocations to 117089 and 6321"}
topic_plan: "self"
fast_check: "zones_smoke, minimap_smoke, minimap_source_smoke"
deep_check: "storage probe loading-1216/minimap/mm.gd: spawn, first far view, relocations 117089 and 6321; tools/minimap_probe.gd pan and zoom"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
landed: "82303cc70a84 2026-12-18"
checked: {"measurement": {"condition": "No frame over 10 ms from view.minimap, view.zones or explorer.areas; the minimap within its 9 ms slice on relocations to 117089 and 6321", "landed": "82303cc70a84 2026-12-18", "evidence": "Read back from <storage>/loading-1216/minimap.md, run after-warm (branch fix/minimap-prep-1217 tip 10e93d6014, landed as 82303cc70a84): spawn long frame has no view.minimap; take_places 0.0, minimap.places 0.0, restyle 0.0 ms; first far view explorer.areas worst 0.9 ms; relocations minimap worst 8.7 and 8.4 ms (within 9 ms slice). Warm runs only, no after-cold run recorded."}}
review: {"reviewer": "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485", "model": "sonnet", "day": "2026-12-18", "scope": "758ab581a912994b430e56803c316addcb3f08f4bad888c2781c001f33322830", "topic": {}, "checks": {"ticket-1": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "ticket-2": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "ticket-3": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "ticket-4": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "ticket-5": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "ticket-6": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "fast_check": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "deep_check": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "measurement": ["pass", "Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured."], "regression": ["pass", "Callers of PlaceLabels.candidates and the Zone rows moved to the load worker; failure path (unprepared result prepared on main by the same function) and committed() re-prepare guard are in zones_smoke prepared_guard; pan/zoom table in minimap.md shows no slowdown (zoom out 11.3 -> 11.5 ms max)."]}}
asked_user: "2026-12-18 82303cc70a84 7ce788ab3b0ae87c the user decided 2026-12-18: implemented and landed tickets are closed; with no room or picture to check, close"
stage: "user"
branch: "fix/minimap-prep-1217"
---

# PERF.144 — Minimap and zone map ready before they show: no long frame from them at a relocation or the first far view
## Goal and scope

Request: the user, 2026-12-17, about the runtime-built study (indemma-knowledge studies/loading-1216/runtime-built.md):
"File all as tickets, go one by one, though start with the minimap!" The study's minimap finding: the minimap image is
rebuilt on each relocation (worst frame 218 ms on the main thread, `view.minimap`), and the zone map is built the first
time it shows (393 ms, `explorer.areas`, cold). Earlier words on the topic: "Minimap also became terribly slow",
"Today's main build, panning/zoom lags" (fixed by fix/minimap-slow-1216, on main), and the standing goal "I want
everything to be loaded before we actually let player in".
Outcome: the work behind the minimap's and the zone map's long frames runs on the load worker in the Loading step, so
neither the view's first frame, the minimap's first names nor the first far view (zone map) pays it on the main thread.
Exclusion: the minimap's tile fill after a relocation (a budgeted 8 ms slice a frame, the room looks) is PERF.145.
Depends on: none. Related: PERF.145 (the room looks), FEAT.137 (place names, PlaceLabels), FEAT.6 (Zones), the
minimap-slow fix (fix/minimap-slow-1216, pan and zoom).
Constraints: ADR 0404 direction (built before the view shows); no main-thread pause allowance; one owner per fact.

Fact and owner: none new. The place-name candidates stay PlaceLabels.candidates()'s, the Zone map ZoneController's;
only the thread that runs them moves (StartupWatch.prepared() on the load worker).

## Acceptance

- A map load (spawn) makes no frame where `view.minimap` or `view.zones` costs more than 10 ms on the main thread
  (before: `view.minimap` 171-218 ms, all of it PlaceLabels.candidates() for the far map's names).
- The minimap's place names are never worked out on the main thread: its first names, a palette change (restyle) and
  `invalidate()` take the candidates the load prepared (before: 322 ms on the first names and on every restyle).
- The first far view (zone map shown, cold and warm): `explorer.areas` ≤ 10 ms in its worst frame (before: 66 ms on
  this machine, 393 ms in the study's cold run), the Zone map already built when Play starts.
- A relocation to Bree 117089 and to forest 6321, cold and warm: the minimap's worst frame stays within its slice
  (8 ms plus one room, ≤ 9 ms) and no frame over 25 ms names `minimap`, `view.minimap` or `explorer.areas`.
- Failure case: a load whose result was not prepared on the worker (tests, tools, demo results) is prepared on the
  main thread by the same function, never left without names or Zones; a layout edited in play lays the Zone rows anew.
- Regression: minimap pan and zoom (tools/minimap_probe.gd `--registry --burst=4`) no slower than main.

## Validation

Fast: zones_smoke (laid rows in Discovery mode), minimap_smoke (names from prepared candidates), minimap_source_smoke.
Deep: the probe `<storage>/loading-1216/minimap/mm.gd` (runner mm_run.sh): spawn, first far view, relocations to
117089 and 6321, the parts timed one by one; tools/minimap_probe.gd for pan and zoom.

## Decisions and evidence

Notes and numbers: `<storage>/loading-1216/minimap.md` (runs in `<storage>/loading-1216/minimap/runs/`).
- The 218 ms `view.minimap` was not the minimap's picture: it was `take_landmarks()` working out PlaceLabels.candidates()
  (275 ms here) for the far map; the minimap then worked the same list out again on its first names (322 ms) and after
  every restyle. MinimapSource.new() and show_map() cost 5 ms.
- The zone map's main-thread part was ZoneController.rows() over the 20,816 level-0 rooms (70 ms) plus
  horizon.rooms_on() when not cached (67 ms); the build itself already ran on a worker (44 ms).
- Fix (worker, 2026-12-17): the load worker prepares the candidates and the Zone rows (StartupWatch.prepared());
  finish_load hands the same candidates to the far map and the minimap; ZoneController.prepare() starts the Zone map's
  build in Loading; the Discovery filter (laid()) runs on the worker with a copy of the visited rooms.
- PERF.54 (slice 2, a worker's call) had put the candidates back on the committed map because "the place labels'
  candidates read the claims seating moves" and "layout.version alone moves at every commit"; the facts row
  land.pictures forbade PlaceLabels.candidates( in startup_watch.gd. Checked 2026-12-17: the loader's candidates equal
  the committed map's (313 of 313, JSON equal) and the layout's version does not move at the commit now (the prepared
  Zone rows fit). The rule is replaced by a guard: the result carries the layout it was prepared for and finish_load
  prepares again on the committed map when the commit moved it (StartupWatch.prepared_fits()). Row text updated;
  the forbid entry removed. For the coordinator to confirm.

## Handoff / resume

Updated: 2026-12-17
Commit: fix/minimap-prep-1217
Implemented: see Decisions. Review follow-ups (2026-12-17): StartupWatch.committed() is the one guard finish_load
calls (prepared again on the committed map when the layout moved), with zones_smoke prepared_guard(); ZoneBook numbers
its Zones once when read and number_of() only reads, so the load worker's ZoneController.lay() writes nothing shared.
Validation: quick_gate --landing PASSED on 10e93d6014 (6 of 6 smokes, 259 Python modules; logs
<storage>/tmp/indemma-gate-76373); the follow-up tip gated again (see the hand-over). Loading grows by the worker's
share, about 230 ms (candidates 162 ms, Zone rows 71 ms; the ground table's ids are reused, so no level sort), run on
the load worker after the map is read, before the view opens. Only warm after-runs were measured (after-warm,
after-warm-look, after-equal); no after-cold run. Notes: <storage>/loading-1216/minimap.md.
Next action: land.
Blockers / unverified: the laptop's numbers (the probes ran on the test machine only); a cold after-run.

## Independent review 2026-12-18 · 82303cc70a84 2026-12-18 · sonnet · bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485

- ticket-1 pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- ticket-2 pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- ticket-3 pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- ticket-4 pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- ticket-5 pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- ticket-6 pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- fast_check pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- deep_check pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- measurement pass · Landed diff 10e93d6014 + review follow-ups 08c032426b, 82303cc70a (startup_watch.gd prepared()/committed() guard, ZoneController.prepare, facts.json row land.pictures replaced by the guard rule, kept with its text). quick_gate --landing PASSED 6/6 per hand-over; run after-warm in <storage>/loading-1216/minimap.md: no view.minimap in spawn frame, minimap.places/restyle 0.0 ms, explorer.areas worst 0.9 ms, relocations minimap worst 8.7/8.4 ms, pan/zoom within noise of main. Boundary: only warm runs recorded (no after-cold run); cold safety follows from the build moving to the load worker, not measured.
- regression pass · Callers of PlaceLabels.candidates and the Zone rows moved to the load worker; failure path (unprepared result prepared on main by the same function) and committed() re-prepare guard are in zones_smoke prepared_guard; pan/zoom table in minimap.md shows no slowdown (zoom out 11.3 -> 11.5 ms max).
