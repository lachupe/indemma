---
id: "FEAT.472"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Release build"
stage: "gate"
branch: "feat/watchdog-472-473"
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
Commit: branch feat/watchdog-472-473
Implemented: src/runtime/core/watchdog.gd (Watchdog: a thread; no frame for 30 s -> the report in the game's log, the
marker STALLED, OS.kill), src/runtime/core/game_log.gd (GameLog, a Logger: user://logs/indemma-<start>.log, every line
led by its local time to the ms, flushed per line; the last 5 kept; its crash hook marks CRASHED on the engine's
"Program crashed with signal", whose backtrace now lands in the file), src/runtime/core/unclean_exit.gd (UncleanExit,
the marker's one owner: user://unclean-exit.json written "running" at the start, removed at a clean exit by
Watchdog.finish() from QuitExit.now() and the watchdog's free). What ran: FrameBudget.stall_words() (the frame under
way: phase, scopes open with ages, owners so far, the kernel's waits; a recursive Mutex round the budget's changes) and
the main thread's /proc state, wchan and run time. Busy points through one API, Watchdog.busy(key, why, most_s) /
done(key): the map load with the warm-up (StartupWatch, 300 s), the quit (the watchdog's _exit_tree, 120 s). Off:
headless (unless INDEMMA_WATCHDOG=1), under the debugger, INDEMMA_WATCHDOG=0; INDEMMA_WATCHDOG_S sets the deadline.
A machine's sleep (a watchdog step 5 s late) restarts the clock. Fact row game.unclean_exit.
Validation: tests/watchdog_smoke.gd (child Godots: block -> ended ~deadline later with the report and STALLED; a busy
hold outlasts the deadline; a crash -> CRASHED + backtrace in the log; a clean end leaves no marker).
Next action: land; then watch the first player reports of a stall.
Blockers / unverified: not run with a window (headless children only); Windows: no /proc (the report says so), the
marker and the kill work there by the engine's API but are untested.
