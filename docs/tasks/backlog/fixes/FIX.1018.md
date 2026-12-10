---
id: "FIX.1018"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1018 — Click-only process starts go through one posix_spawn helper (no fork of the whole game)
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

Godot's process start is fork() of the whole game (page tables copied, a stall that grows with the heap). After PERF.63
four click-only starts remain in the game process: demo_entry.gd (Demo studio, OS.create_process of the game binary) and
OS.shell_open in log_settings_dialog.gd, live_capture.gd, command_runner.gd (open a folder). Proposal from the freeze lane
(`freeze.md` in the storage folder's hunt notes): one spawn helper in our GDExtension using posix_spawn (glibc: CLONE_VM|CLONE_VFORK, no
page-table copy), and the lists of tests/main_thread_waits_smoke.gd for OS.create_process and OS.shell_open go to zero in the
game (the launcher is its own small process).

Fact and owner: none

## Acceptance

- OS.create_process and OS.shell_open are called nowhere in the game outside the launcher; the helper starts the same programs on Linux, Windows and macOS.

## Validation

tests/main_thread_waits_smoke.gd with the two lists emptied; a start of the Demo studio and of "open folder" by hand.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding freeze.md, "Still spawning from the game process"; row 20. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures
