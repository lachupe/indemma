---
id: "PERF.145"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Minimap"
verification: {"measurement": "After a relocation to 117089 and to 6321 the arrival's minimap tiles are complete within 3 frames of the view showing and no frame spends more than 9 ms in minimap (mm_run.sh relocation runs, cold and warm)"}
topic_plan: "self"
fast_check: "minimap_smoke, minimap_lines_smoke"
deep_check: "storage probe loading-1216/minimap/mm.gd via mm_run.sh (relocations 117089 and 6321, cold and warm, look parts); tools/minimap_probe.gd --registry --burst=4 pan and zoom"
implementers: ["01a293a6-f58b-7121-8b24-d4e9263c7633", "Minimap"]
stage: "handed-over"
branch: "perf/mmload1220"
worktree: "mmload1220"
stage_note: "Minimap preload during startup before login. Worker prepares all visible levels. Offline login and discovery switches tested. Gate pending."
assignment: {"session": "01a293a6-f58b-7121-8b24-d4e9263c7633", "name": "Minimap", "machine": "archalpha", "worktree": "mmload1220", "branch": "perf/mmload1220", "started": "2026-12-20T17:21:14Z"}
---

# PERF.145 — Minimap room looks cost 0.27 ms a room on the main thread: after a relocation the tiles fill over up to 30 frames at the 8 ms slice
## Goal and scope

Request: found while working PERF.144 (the user, 2026-12-17: "File all as tickets, go one by one, though start with the
minimap!"; standing goal "I want everything to be loaded before we actually let player in").
Outcome: after a relocation the minimap's tiles for the arrival are drawn before or as the view shows, not over up to
30 frames. Measured (2026-12-17, test machine, warm): Minimap.look() costs 0.25-0.27 ms a room on the main thread
(Bree 117089: 384 rooms, 97 ms; forest 6321: 1,049 rooms, 288 ms), of it edges() 34 %, source.links() 27 %,
one_ways() 21 %, roads 14 %. make_tiles() spends its 8 ms slice a frame: 9-10 frames in Bree, 29-30 in the forest.
Options: cheaper looks (one read of a room's exits and secrets per look instead of per side and per neighbour), looks
worked out where the catalogue is not written (a relocation hold, study row 5), or both.
Depends on: none. Related: PERF.144.
Constraints: tests guard rules; no main-thread pause allowance; pan and zoom (fix/minimap-slow-1216) not slower.

Fact and owner: minimap.cell (src/runtime/hud/minimap_source.gd) for the grid; the looks are Minimap's.

## Acceptance

- Play waits for the starting minimap tiles and room data on every level permitted by the active discovery mode.
- Changing profiles respects the new discovery state. Reveals refresh affected rooms without rebuilding the world.

- After a relocation to 117089 and to 6321 the arrival's minimap tiles are complete within 3 frames of the view
  showing, and no frame spends more than 9 ms in `minimap`, measured by the mm_run.sh relocation runs, cold and warm.
- Regression: tools/minimap_probe.gd pan and zoom no slower than main; minimap_smoke and minimap_lines_smoke pass.

## Validation

Fast: minimap_smoke, minimap_lines_smoke (the looks and strokes unchanged).
Measure: the probe `<storage>/loading-1216/minimap/mm.gd`, runner `mm_run.sh cold|warm LABEL` (relocations to 117089
and 6321, 600 frames each: the minimap's worst frame, its busy frames and the look() parts), cold and warm, before and
after. Regression: tools/minimap_probe.gd `--registry --burst=4` (runner `<storage>/loading-1216/minimap/pan_run.sh`) on
main and on the branch.

## Decisions and evidence

2026-12-20, user, ADR 0445: “Do it. Preload the minimap and its data before we let the player in.”

Numbers: `<storage>/loading-1216/minimap.md`.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: none
Validation: none
Next action: choose between cheaper looks and a relocation hold.
Blockers / unverified: none

## Startup requirement 2026-12-20

User: “Do this at startup as well. Before login in”. Prepare on startup behind the login window. Check that the normal password form and Play both wait, including a change of profile during preparation.

## Startup and travel evidence 2026-12-20

Headless offline whole-client run with model preload enabled at 9dcaac7ed1, no live character. <storage>/perf/minimap-1220-check/login-warm.gd and login-warm.log. Login and Play blocked throughout minimap preparation with the HUD hidden. All 30,057 rooms and nine starting tiles ready by 23.439 s, before login opened at 56.738 s after the other work. Each move to 117089 and 6321 filled in one frame with zero look misses. Busy machine, functional proof only. Login dialog smoke also checks a profile change during preparation. Startup monitor smoke passed separately, 1,701 checks. Full discovery smoke passed 89 checks with a worker group allocator warning on exit. Rendered cold/warm timing and pan comparison pending an exclusive measurement window.
