# 0546 — The game opens no folder or file: it shows the path and copies it
Status: accepted
Date: 2026-12-24   Decided by: the user
Tags: interface, process, main-thread   Tickets: FIX.1018

## Evidence
The user, 2026-12-24: "We should not open a folder at all, i think. Which one is it, do we even support it still?" and then "Do A".

## Context
The game opened folders and files in the desktop's programs, and offered the demo studio as a second process. Godot
starts a process by forking the whole game, which pauses the main thread.

## Decision
The game, everything outside the launcher, starts no process for the desktop and opens no folder or file. Where the
player wants one, it shows the full path and copies it to the clipboard. The demo studio has no menu entry and is
started from the command line. The launcher keeps its button for its log folder, for when the game will not start.

## Why
Offered with the decision: the change is small and needs no native code or three-platform builds.

## Consequences
The posix_spawn helper proposed in FIX.1018 is not built. tests/main_thread_waits_smoke.gd allows OS.create_process and
OS.shell_open in the launcher only.

## Sources
FIX.1018.
