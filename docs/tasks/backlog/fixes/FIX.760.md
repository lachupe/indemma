---
id: "FIX.760"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.760 — Launcher on Windows: check renaming the running launcher and its pack, the aside window, the working folder, sharing modes
## Goal and scope

The launcher (FEAT.424, ADR 0207) has only run on Linux. Its Windows paths are unverified (review
`storage/reviews/2026-12-01/launcher.md`, finding 13). On a Windows machine, with a release built by
`tools/release/build.sh --platform=windows`, check and fix where needed:

- The switch moves the running `launcher.exe` and `launcher.pck` to `.previous/` (slice 3 replaced `.old`). A running
  .exe/.dll can be renamed; a data file opened without FILE_SHARE_DELETE cannot: does Godot 4.7.2 keep the main pack
  open between reads? If the move fails, the switch stops and says "close the game and Retry"; it must not loop.
- Between moving the running file aside and moving the new one in, `launcher.exe` does not exist; a crash there
  leaves the journal, which only a launcher can finish. Decide whether the window is small enough.
- After a switch the old launcher keeps running on a replaced launcher.pck until it restarts: any resource loaded in
  that window comes from the new pack with the old directory.
- The game's working folder: off Windows a shell sets it to the install folder; on Windows the launcher relies on
  being started in its folder (a double click). Check a shortcut started elsewhere.
- `.previous/` cleanup of a launcher.exe that is still running (the old process exiting late).

## Acceptance

- On Windows: a launcher-only folder installs a release, updates itself once (restart), updates one pack, goes back,
  and starts the game; Retry after a failed switch converges without a re-download.

## Validation

A Windows run (the user's or a tester's machine); the launcher's log lines for each step.

## Decisions and evidence

- 2026-12-01: filed from FEAT.424 slice 3 (finding 13 of the launcher review). Needs a Windows run; nothing checked yet.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing
Validation: none
Next action: a Windows build and run as above
Blockers / unverified: a Windows machine

### Slice 1 (2026-12-04/05, under Wine on the test machine; no real Windows yet)

- A launcher-only folder from the Windows download installed the private test release over http (22 files, 2.53 GB,
  about 40 s from the local server) and the installed indemma.exe loaded every pack headless; a second start from
  another working folder (Z:\ path started from /tmp) found the install and fetched nothing.
- Not checked yet: the rename of the running launcher.exe/launcher.pck during a self-update (needs an update that
  changes the launcher), the aside window, Retry after a failed switch; the user's real Windows machine (v0.0.1).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (3965d2ba29 2026-12-02 FIX.760: the launcher reads the Windows task list whole (Wine's taskli); not re-verified by picture.
