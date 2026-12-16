---
id: "FEAT.472"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Release build"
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
