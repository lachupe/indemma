---
id: "FIX.913"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "dac59524029e 2026-12-05"
stage: "shots"
prove_by: "test_drawn_frames.py"
branch: "fix/headless-load-hang"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.913 — A headless start never finishes loading (hud_capture --sheet after Built Bree; the macOS app check: no map within 600 s)
## Goal and scope

Two reports of a headless start that "never finishes loading" (2026-12-04): (a) tools/hud_capture.gd --sheet on the
test machine (the FEAT.503 capture, `<storage>/fix503/VIEWS.md`) sat after "Built Bree" until --limit=420 ran out, on
the GPU run and on a plain --headless run; (b) the exported macOS app started headless on GitHub's macos-15 runner
(run 47417343720, job "macOS test app", tools/release/macapp/appcheck.sh on branch ci/macos-app) logged no ERROR and
"no map loaded within 600 s".

Neither is the load. What was found:

- (a), plain --headless: the load ends (a diagnosed run on this branch: `Loaded 30035 map rooms`, `app.loading` false,
  then "Built Bree" 8 s later). The capture then awaits RenderingServer.frame_post_draw in take_window(), which never
  comes under the headless display server (the engine draws no frame there), so it waits until its own limit. A
  capture cannot work --headless at all.
- (a), the GPU runs (`<storage>/ux-1203/pictures/fix503-{before,after}/sheet/run`): godot.log stops at the engine's
  banner and Vulkan line (before) or at "Long frame 18" (after), the load average falls to 0.08, and hud_capture's own
  420 s timer never fires (headless_gpu_run's 600 s timeout, exit 124): the main loop itself stood still at the start,
  on both commits (5a1a7ab19 and 89272aac4), neither of which holds FIX.821 round 1. Not a loading wait; the same
  capture kinds passed on Xvfb that morning. Unexplained (an Xvfb/NVIDIA present that never returns is the likely
  place); not retried here, because a landing package was running (captures never during a package).
- (b): app-arm64.log holds only stderr (the bindings warnings, FIX.912); not even the engine's banner, which every run
  prints to stdout first. A release build buffers stdout when it goes to a file
  (application/run/flush_stdout_on_print defaults to false outside debug builds), so appcheck.sh's grep for
  "Loaded N map rooms" could not see it whether or not the map loaded.

Owned paths: tools/lib/headless_world.gd (require_drawing()), tools/hud_capture.gd, project.godot.

Fact and owner: none (a tool's guard and an engine setting; no facts.json row decides them).

## Acceptance

- A capture started --headless says why and stops at once instead of waiting for a frame: every tool that awaits
  frame_post_draw asks HeadlessWorld.require_drawing() first (hud_capture now; the others on a falling ratchet).
- A release build's stdout reaches a file or pipe line by line (flush_stdout_on_print), so the macOS app check reads
  the game's own lines; its rerun shows "Loaded N map rooms" or the real place it stops.
- The game's main scene started --headless (the app's path, auto_load) loads its map on Linux.

## Validation

tests/test_drawn_frames.py (ratchet tests/drawn_frames_ratchet.json, 34); the map smokes that start headless the way
hud_capture does and await `not app.loading` (character_sheet_smoke and the rest) keep holding that the load ends;
the main scene run --headless once on the test machine; quick_gate. The macOS job rerun is the coordinator's.

## Decisions and evidence

- No change to loading: nothing in it waits for a drawn frame headless (ShaderWarmup.begin() returns at once under
  the headless display server, so holding_load() is false and view_held stays false).
- macOS log: `gh run download 47417343720 --repo lachupe/indemma -n macos-app-logs`.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: fix/headless-load-hang
Implemented: HeadlessWorld.require_drawing() and hud_capture's guard; the drawn-frames ratchet; flush_stdout_on_print.
Validation: see the branch's gate
Next action: rerun the macOS app job; retry the FEAT.503 sheet capture on the GPU when no package runs
Blockers / unverified: the GPU capture's frozen start (environment, unexplained)
