---
id: "FIX.42"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.42"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2678-2694"
closed: "2026-10-16"
---

# FIX.42 A 77-second stall at the session's start

## Current triage

Closed by the user, 2026-10-15 ("close fix 42"). The first half (no build of MMapper's pre-login position) is
on main (6d220e01). The 77 s first draw is the Intel iGPU's cold shader compile, docs/warmup-intel.md's subject;
a long first frame seen after the warm-up work is a new fix.

Evidence: ["TODO.md:2678 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2678–2694

- **FIX.42 A 77-second stall at the session's start** (F H · U H · I M · C M) *the second run's log, 2026-10-03
  (godot-134913.log:9-14, release build on aza, NVIDIA)*: the first room built was a stale one (MMapper's position
  before login was "At the Ruins of an Old Barn", all-2026-10-03-134913.log:4, so The Dwarven Halls of the Blue
  Mountains were built: 37 rooms in 117.6 s), and frame 253 took 77 s, 76.3 s of it in `draw` with the main thread
  blocked: most likely the GPU compiling pipelines at the first draw (the shader warm-up's subject). Two things to
  fix: no building of MMapper's pre-login position (wait for the character's first room), and the warm-up for
  the first draw. Also at that start: "found.json: rules changed" (G:6) and "6 hand positions no longer match" (G:8).
  **The first half done 2026-10-03** (CHANGELOG): a position while MUME is disconnected is not taken.
  The second half (the 77 s first draw) is left as it is (the user, 2026-10-03: "Leave FIX.42 be then, if it might
  be the graphics card"); look again only if it shows after the warm-up work or on another machine.
  **Checked 2026-10-08:** the log's own second line says "Forward Mobile - Intel(R) Graphics (ARL)": the stall was on
  the ThinkPad's iGPU, not on aza's NVIDIA as the heading says. The first half is on main (6d220e01;
  tests/free_travel_smoke.gd, "a position MMapper replays while MUME is not connected is not taken"). The second half
  has its cause measured since: archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21), the cold start (133.7 s in the drawing with no shader
  cache: the renderer compiles in the frame it first draws), the subject of docs/warmup-intel.md. aza's game logs
  (2026-10-03 to 10-05, NVIDIA, Forward+) have no long frame at all. Open only as a start on the ThinkPad after the
  warm-up work, read from its godot.log (*live*, the other machine).
