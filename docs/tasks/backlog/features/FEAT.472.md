---
id: "FEAT.472"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "2d3d2557f329 2026-12-16"
closed: "2026-12-16"
---

# FEAT.472 — A watchdog thread (no frame for 30 s: log what ran, mark an unclean exit, exit) and timestamps on log lines
## Goal and scope

The user's game crashed at 00:53:41 on 2026-12-03 (FIX.818) and its core dump ran until 00:58:27: 4 m 46 s the user saw as a frozen window (Fable's analysis <storage>/fable-1203-crash/ANALYSIS.md, sections 1, 2, 6; the coordinator confirmed in the journal).

A watchdog thread: when no frame has finished for 30 s it writes to the log what was running (the long-frame
breakdown the game already has), writes an unclean-exit marker in the user folder, and exits. Timestamps on the game's
log lines.

## Acceptance

- A stuck main thread ends the game in about 30 s with a log line saying what ran; log lines carry times.

## Validation

a smoke that blocks the main thread on purpose.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after FIX.826
Blockers / unverified: none

## Branch review 2026-12-16

Branch origin/feat/watchdog-472-473 (reviewed 2026-12-16): one commit builds the Watchdog (hang detect), the timestamped GameLog, the unclean-exit marker, the launcher notice and smokes for FEAT.472 and FEAT.473; main has none of it (no watchdog.gd, game_log.gd, unclean_exit.gd). Left: rebase by hand (about half a day; 9 conflicts in frame_budget.gd, startup_watch.gd, map_explorer.gd, launcher_run/window, atomic_file, facts, export_presets, reworked on main), then land; fold FEAT.565's ladder marker into it; FEAT.504 (crash report send) depends on FEAT.473.

## Slice 2026-12-16 (feat/472-watchdog-1216)

Re-done on main from the old branch's spec. Watchdog (src/runtime/core/watchdog.gd): a thread; no frame for 30 s ->
FrameBudget.stall_words() and the main thread's /proc state written to the game's log, the marker set "stalled", the
process ended. Busy holds: the map load (300 s, StartupWatch) and the quit (120 s). Off headless, under the debugger
and with INDEMMA_WATCHDOG=0. GameLog: user://logs/indemma-<start>-<pid>.log, every line led by its local time to the
ms, written through IoQueue (no main-thread file write), flushed at once after the engine's crash line; the last 5 kept;
added to the engine's loggers by MapExplorer. UncleanExit owns user://unclean-exit.json (facts row game.unclean_exit).
The watchdog thread waits through WorkerPause; no blocking-call allowance was raised. A stop inside a start stage
leaves StartLadder's stage open, so the ladder takes its rung as for any death there; no ladder stage was added.
Tests: watchdog_smoke (blocked main thread ended at the deadline with the report; a hold outlasts it; a crash marks
"crashed"; a clean end leaves none), launcher_unclean_smoke, launcher_run_smoke, architecture_smoke, frame_budget_smoke.
Unverified: a windowed run; Windows (no /proc: the report says so).
Review 2026-12-16 (LAND-WITH-NOTES, storage review-perf2-472.md): Watchdog.stop() no longer waits out the watcher's
100 ms period (it sleeps in 2 ms slices and checks its stop flag); a game started without the launcher keeps an unread
stalled or crashed marker as `earlier` and writes it back at its clean quit, so the launcher still shows it.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
