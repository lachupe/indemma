---
id: "PERF.320"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"scenario": "The window is gone within 0.3 s of the close request and the saves are whole"}
topic_plan: "self"
fast_check: "closing_panel_smoke, unseen_window_smoke, pipeline_cache_smoke"
deep_check: "landing gate and a timed quit in a real window"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/320-quit-window-1231"
worktree: "mume3d-quit-window"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-quit-window", "branch": "perf/320-quit-window-1231", "started": "2026-12-31T10:15:33Z"}
---

# PERF.320 — The window closes at once when you quit; the saving finishes behind it
## Goal and scope

Request: asked by the Performance session on 31 December 2026, "Should I make the game's window close at once when you quit, with the saving finished in the background?" The user: "Yes".
Outcome: on a quit the window, the sound and the game's connection are gone at once. The process lives on unseen until everything is saved, then ends. The closing messages go with the window.
Why: on the laptop a quit took 8 to 13 s in three logs of 29 December, nearly all of it the engine writing its 730 to 750 MB pipeline cache. PERF.306 found that the write itself cannot be made faster.
Depends on: none. No bake.
Constraints: FIX.190 (the quit ends without the free), PERF.306 (no drawing while the cache is saved), facts render.pipeline_cache_saved and window.unseen_draw. Nothing that is saved today may be lost.

Fact and owner: new, whether an earlier game of this user folder is still saving; one owner beside QuitExit.

## Acceptance

- The window is no longer on the screen, nor in the taskbar, within 0.3 s of the close request, on X11 (XWayland included) and on Windows; on macOS and Wayland too, or a stated fallback.
- Sound is silent and MUME and MMapper are left as at a quit today, before the long save begins.
- Everything a quit saves today is saved, and the pipeline cache is whole. The process always ends: the watchdog's limit still holds with no window to show it.
- A game started again while the earlier one is still saving does not read a half-written cache and loses nothing of either game's settings: it waits, says so in plain words, and then starts with the whole cache. A marker left by a game that crashed holds nobody up.
- Where the window cannot be hidden, the quit is as today, with its closing messages.

## Validation

closing_panel_smoke, unseen_window_smoke, shader_warmup_smoke, no_early_open_smoke, pipeline_cache_smoke, a new test of the marker and of a second start, and a timed quit in a real window. The user's look on the laptop and on Windows.

## Decisions and evidence

- Godot 4.7.2 refuses to hide its main window (Window.hide: "Can't change visibility of main window"), and has no other call for it; minimising did nothing on a screen without a window manager. Tried on 31 December (storage/topics/quit-window-1231).
- So the hiding goes through the native library the game ships (native/mumecore_godot), with the handle from DisplayServer.window_get_native_handle. Proposed: X11 withdraws the window, Windows uses ShowWindow with SW_HIDE, macOS orders it out.
- The engine reads the pipeline cache before any script runs and throws away a file shorter than its header names. So a second start cannot only wait: it waits and then starts itself again, for which RendererChoice.restart exists; the launcher can wait before it starts the game.

## Handoff / resume

Next action: build it, after PERF.102 leaves the worktree mume3d-under-body.
Blockers / unverified: Wayland and macOS are not tried.

## Note 2026-12-31

Handed over 2026-12-31: perf/320-quit-window-1231 @ 33c6c8bb5f731648b8186adbed35c39426b80075, can land before the bake. Review ACCEPT WITH FIXES, findings 1 to 7 fixed; gate PASSED on the tip. Measured in the real game under Xvfb: window gone 0.04 and 0.08 s after the close message, process gone after 1.7 and 2.7 s, cache 75 to 110 MB. Not shown: a real desktop and the laptop's cache of about 740 MB, Windows (the library builds and loads under wine), macOS (never compiled), a real restart through play.sh or run.sh. Native Wayland and a fullscreen window on macOS keep the old quit. A checkout needs tools/build_native.sh --only=mumecore_godot once. Done when the user has tried it on the laptop and on Windows.
