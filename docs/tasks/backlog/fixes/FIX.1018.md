---
id: "FIX.1018"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Tickets Verification", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "4a317362f8c0 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1018 — Click-only process starts go through one posix_spawn helper (no fork of the whole game)
## Goal and scope

The game opens no folder and no file (ADR 0546; the user's words under "Decision 2026-12-24"). Instead it shows the path and copies it to the clipboard: #rules and "Rules folder", the session logs, the sounds folder, the import folder, and opening a rules file from the Keys page. The Demo studio menu entry is dropped; it starts from the command line (`./demo.sh`). The launcher's button that opens its log folder stays, for when the game will not start.

Before this decision the ticket proposed a native posix_spawn helper:

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

Godot's process start is fork() of the whole game (page tables copied, a stall that grows with the heap). After PERF.63
four click-only starts remain in the game process: demo_entry.gd (Demo studio, OS.create_process of the game binary) and
OS.shell_open in log_settings_dialog.gd, live_capture.gd, command_runner.gd (open a folder). Proposal from the freeze lane
(`freeze.md` in the storage folder's hunt notes): one spawn helper in our GDExtension using posix_spawn (glibc: CLONE_VM|CLONE_VFORK, no
page-table copy), and the lists of tests/main_thread_waits_smoke.gd for OS.create_process and OS.shell_open go to zero in the
game (the launcher is its own small process).

Fact and owner: none

## Acceptance

- The game (everything outside the launcher) calls neither OS.create_process nor OS.shell_open.
- Each of the five places shows the full path and puts it on the clipboard; no label or help text there says a folder or file is opened.
- There is no Demo studio menu entry; `./demo.sh` starts the studio.
- The launcher's button still opens its log folder.

## Validation

tests/main_thread_waits_smoke.gd with only the launcher in the two lists; tests/client_effects_smoke.gd, client_import_smoke.gd, live_capture_smoke.gd, demo_studio_smoke.gd, menu_smoke.gd, architecture_smoke.gd. By hand: paste after each of the five places.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding freeze.md, "Still spawning from the game process"; row 20. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Check 2026-12-17

Verdict: still real. On main 65f370d5d1 the game still spawns from its own process: OS.create_process in
src/runtime/features/demo_entry.gd, OS.shell_open in src/runtime/hud/live_capture.gd and
src/runtime/app/command_runner.gd (log_settings_dialog.gd no longer calls it); tests/main_thread_waits_smoke.gd still
lists them. The fix is a native posix_spawn helper in the GDExtension with Windows and macOS paths, more than one
bounded problem; as the record says, build it in its own session. Not started here.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Red on main 2026-12-23

main_thread_waits_smoke red on main c63e3ed04 (source A: rented machine, session c330392c, board 398f74604f84): inspector_attach.gd:143 connects on the main thread. FEAT.737 deleted InspectorAttach at 4b883223d7, so this may be gone on newer main; recheck before work. (This ticket empties the test's OS.create_process lists.)

## Check 2026-12-24

Read on origin/main 95d38da78b; no code changed, nothing built or run. The fault is still there: OS.create_process in src/runtime/features/demo_entry.gd:12; OS.shell_open in src/runtime/app/command_runner.gd:45, src/runtime/hud/live_capture.gd:147 and src/runtime/hud/sound_page.gd:59 (the last is newer than the record; log_settings_dialog.gd no longer calls it). There is no red test for it: tests/main_thread_waits_smoke.gd allows these callers, and the 12-23 red was inspector_attach.gd, which is gone from src (not rerun). Not started: the fix is native code across three platforms and must not be pushed unbuilt. It needs: (1) a spawn class in the GDExtension (band_body looks the natural home, not checked) using posix_spawn/posix_spawnp on Linux (xdg-open for folders) and macOS (/usr/bin/open), CreateProcessW and ShellExecuteW on Windows; it returns the pid (demo_entry reports failure from it) and reaps children; (2) the four callers moved to it, with no OS fallback; (3) the test's two lists reduced to the launcher files and log_settings_dialog.gd dropped; (4) a build and a run on Linux (tools/build_native.sh), the Windows cross-build and the macOS build (tools/release/native.sh, CI), and a hand start of the Demo studio and of open folder.

## Decision 2026-12-24

The user, 2026-12-24: "We should not open a folder at all, i think. Which one is it, do we even support it still?" and then "Do A", where A, as offered, is: "show the path and copy it to the clipboard instead, in all five places above, and drop the Demo studio menu entry (it can still be started from the command line). Keep the launcher's button, for when the game won't start. FIX.1018 then becomes a small script change with no native code or three-platform builds." The five places: #rules / "Rules folder"; Game > Open session logs; Settings > Sound & Alerts > Open my sounds folder; Client language documents > Open import folder; Keys settings, opening a rules file (the file path, not the editor). This replaces the posix_spawn helper of the 2026-12-09 proposal and of the check of 2026-12-24.

## Built 2026-12-24

fix/1018-refix-1224@cfb4e0830d, pushed, not handed over. PathTeller (src/runtime/core/path_teller.gd) shows and copies the path in all five places; Demo studio menu entry and demo_entry.gd gone (./demo.sh starts it); main_thread_waits_smoke allows only the launcher; tests and docs adjusted. Unrun: everything (Godot, tests, import, gate). path_teller.gd.uid was written by hand in Godot's format because no import could run: check an import keeps it. By hand still: paste after each of the five places, and see that the Info tab, the Sounds page line, the import status line and the Keys note show the path.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
