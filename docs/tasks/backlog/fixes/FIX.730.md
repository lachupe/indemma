---
id: "FIX.730"
kind: "fix"
status: "done"
priority: "P2"
area: "release"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.730 — Release build on Wayland (Hyprland, Intel): the restart into the Mobile renderer freezes before its first frame
## Goal and scope

A tester-facing hang (FEAT.418). On the laptop's screen (2026-11-30 08:40: Hyprland on Wayland, Intel ARL, fresh user
data, `./play.sh -- --room=110` of the R4 build), the first start ran on Vulkan Forward+, chose Mobile for the
integrated GPU and quit with 75; play.sh started it again, and the second start froze. Its window kept one frame
("Starting 27 %, Compiling shaders 0/122") from 08:41 to 08:49. The logs say the second process never reached a frame
of its own: frames.jsonl is the first run's (frames 0-123), and the second run printed nothing, not even Godot's
banner. Godot warned "FIFO protocol not found! Frame pacing will be degraded" (the compositor lacks Wayland's fifo-v1).
The laptop's first off-screen try under cage hung the same way until MESA_VK_WSI_PRESENT_MODE=mailbox and
--disable-vsync. Owned: tools/release/build.sh (play.sh, override.cfg); the renderer choice and its restart
(src/runtime/app/renderer_choice.gd) only if the cause is there.

## Acceptance

- On the laptop's Hyprland the release starts, switches to Mobile, restarts and reaches the world (room 110 drawn),
  from fresh user data, twice in a row.
- The chosen fix is the cause's, not a per-machine flag: either the window or present mode a release uses on Wayland,
  or the restart path.

## Validation

The laptop's matrix (below), then a retry of the fixed build on its screen.

Named checks: a new test: test_release_wayland_restart.py (to be written by the fix: the release start script's restart path sets a present mode that does not hang on Wayland without fifo-v1); the live check is the laptop's matrix.

## Decisions and evidence

- 2026-11-30: arch storage/tmp/release-r4/laptop-try/on-screen/ (logs/, screen/t120,t300,t540.png, run-screen.log).
- Matrix asked of the laptop (each from fresh XDG data, `-- --room=110`):
  1. `./play.sh --display-driver x11 -- --room=110` (XWayland): does the restart reach the world?
  2. `./play.sh --rendering-method mobile -- --room=110` (Wayland, no restart): does a first start on Mobile freeze?
  3. Like 2 with `--disable-vsync`, and like 2 with MESA_VK_WSI_PRESENT_MODE=mailbox set.
  If 2 freezes and 3 does not, the cause is Mobile + FIFO present without fifo-v1, and the release sets a non-blocking
  vsync mode on Wayland (display/window/vsync/vsync_mode = mailbox in override.cfg, where Godot falls back by itself).
  If 2 runs and only the restart freezes, the restart path is the cause (a second Wayland window while the first one's
  surface is still going away). If only 1 runs, the release prefers XWayland on Linux.
- 2026-11-30 09:56-09:59, the laptop's answer (arch storage/tmp/release-r4/laptop-try/matrix/, CASES.txt): none of
  the five runs froze (X11, Mobile first start, --disable-vsync, mailbox, and the exact R4 path Forward+ restarting
  into Mobile), each with share/install.cfg pre-answered. A sixth run on the R4 path with no answer froze: the "Data
  collection program" question opened over the loading card (24 %, shaders 0/122, 16.9 s) and frames stopped at frame
  137 (4-default-with-question-frozen-t90.png). Vsync, present mode, X11 and the restart are ruled out.
- Fix at the cause's class: a window nobody asked for waits for the start to settle. MapContext.starting() (a map
  loading, or StartupMonitor.is_active(): the shader warm-up and the settling after it) is the one rule, and
  FindsShare's offer waits for it besides the quiet gate (FIX.721). finds_share_smoke checks that the offer waits while
  the start is under way and comes once it has settled. Why the dialog stops the frames inside the engine is not
  known (suspected: the dialog's first canvas pipelines asked on the main thread while the warm-up holds the load and
  the device compiles); the laptop retry on a fresh install with the question left to open is the proof.
- 2026-11-30 10:10, the laptop's correction (the user's run 5): not a hang. The first start waited for the answer (the
  fps line and the loading timer stopped drawing, so the window looked dead) and went on after Join. And the question
  was asked twice in one start, once before the restart into Mobile and once after. Follow-up: MapContext.starting() is
  true also before the run has begun (not StartupMonitor.is_settled()), so the process that restarts into Mobile
  (RendererChoice.check_at_start(), before its load) never asks; the one question comes after the restarted start has
  settled. The user (via the Coordinator): move the question out of the game start into the launcher, once per install
  (FEAT.424).

## Handoff / resume

Updated: 2026-11-30 CET
Commit: fix/release-wayland-freeze-2 (see the hand-over)
Implemented: the data collection question waits until the start has begun and settled (MapContext.starting())
Validation: finds_share_smoke; quick gate
Next action: the laptop: a fresh install on the R4 path with no install.cfg: no wait, one question, after the world is drawn
Blockers / unverified: why an open AcceptDialog holds the start (the question moves to the launcher, FEAT.424)

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## State 2026-12-17 (old-bugs batch 12): the fix is on main; the laptop's run on a release is wanted

- On main: src/runtime/features/finds_share.gd offer_when_quiet() makes the Data collection offer only once
  `ctx.map.starting()` is false (src/runtime/app/map_explorer.gd: `loading or not startup.is_settled()`), so the process
  that restarts into Mobile never asks and the one question comes after the restarted start has settled.
  tests/finds_share_smoke.gd checks it (no offer while starting, the offer once settled). FEAT.442 moves the question into
  the first-start wizard and keeps this rule ("the start never waits on it").
- Open: the acceptance is a run on the laptop's screen, and none is recorded since 2026-11-30.
- Wanted: the laptop (Hyprland on Wayland, Intel), a current release build, `./play.sh -- --room=110` from fresh user data,
  twice: Forward+ start, the switch to Mobile and the restart, room 110 drawn, one question at most and only after the
  world is drawn.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
