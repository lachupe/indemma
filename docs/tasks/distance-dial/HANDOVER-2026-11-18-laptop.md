# Handover, World scale + performance track on the ThinkPad, 2026-11-18

Session: the laptop side of World scale (the user's brief: three probes, FEAT.300, then FEAT.309 point 1 and FEAT.307 on
separate branches; client only, no bake). Arch was unreachable from the laptop from about 16:00 (no route to its
address), so nothing below was posted on the channel: **this file is the PLEASE LAND**. The user, 2026-11-18: "wait for
arch"; the desktop coordinator lands.

## PLEASE LAND (no bake needed: client code, tests and docs only)

| Order | Branch | SHA | Ticket | Gate (on the ThinkPad) |
|---|---|---|---|---|
| 1 | feat/dial-budget-300 | 1d6cb9445 | FEAT.300 | quick_gate PASSED, handover_check ok |
| 2 | feat/walk-camera-309 | 2704fbc25 | FEAT.309 point 1 only (ticket stays open) | quick_gate PASSED, handover_check ok |
| 3 | feat/mouse-look-307 | 1174a0fcc | FEAT.307 | quick_gate PASSED (PYTHON_JOBS=2), handover_check ok; stacked ON feat/walk-camera-309 (land 2 first, or 3 alone brings 2) |
| 4 | docs/laptop-perf-1118 | this branch | — | text only |

Each carries a `Changelog:` trailer. Branches 1 and 2 are based on main 9824a5b50, branch 3 on branch 2.

**Why the laptop could not land them itself** (the user asked it to): `land.sh` says every branch needs a bake, main's own
checkout too: `stale from read: code:facts (); code:planes (); code:world ()` with no file named. Cause: `bake/manifest.py
code_key()` puts the Python and numpy versions into every code key, and the laptop's (Python 3.14.4, numpy 2.3.5) differ
from the baking machine's. Proposed ticket: a landing whose code files are unchanged should not count a different
interpreter as stale on a machine that does not bake (or record the versions as a knob that `stale.py` names).

## What was built
- **FEAT.300** — one `budget` table in data/render/distance_dial.json, a row per small-prop detail tier; caps (never raises)
  count_far and most_extra of trees / undergrowth / small stones, and the forest band's extra ranks (`filler_extra`, was
  `filler.extra_cap`). Read only through `DistanceDial.count_far()/most_extra()/filler_extra()`. Near tier (the Laptop
  preset): trees 3, undergrowth 2, stones 2, filler 2500. Plus `FarTree`: classic trees get a far level of detail through
  their own vertices (~50 triangles), drawn where a tree is ~12 px tall. Tests: distance_dial_smoke (the budget only
  lowers), far_tree_smoke. Not done: the before/after table at the four places (the probes, below), point 5.
- **FEAT.309 point 1** — Settings > Interface > Walking camera in third person: Off / Gentle / Normal (default Normal =
  today's). Saved client-wide.
- **FEAT.307** — Settings > Interface > Mouse turns the camera in third person (off as shipped). One pointer state,
  `MouseLook` (CameraController.look, BodyContext.look) for first and third person; Escape frees/takes back the pointer
  exactly as in first person (the user: "use exactly the same"). A held key to free the pointer was NOT built (first
  person has none; Alt is the ghost's step): the user's question, in the ticket. Tests: mouse_look_smoke (fast),
  first_person_smoke third_person_mouse() and input_routing_smoke (map tier, both passed on the laptop).

## Performance findings (full report: laptop-perf-2026-11-18.md beside this file)
1. **The ThinkPad's GPU runs at 190-300 MHz of 2100 under game load**: the firmware holds the package to **13 W
   sustained** in the `balanced` platform profile (intel-rapl-mmio PL1; the MSR's 57 W does not bind). CPU work (builds,
   the S1 scanner, other sessions) takes that budget from the GPU. Every frame is GPU-bound (renderer CPU 2-19 ms, GPU
   80-220 ms). The user's choice: `performance` raises the limit but crashed the machine on 10-07.
2. **Geometry is 3-5x that of 2026-10-29** (Bree 0.15 -> 0.48 M visible primitives, zoom 150 3.4 -> 6.85 M).
3. **In Bree 88 % of primitives are SideDraw's kit walls**; LOD-less props (shelf 74 k triangles in 16, crops 71 k,
   flowers 69 k). Half resolution gains nothing there: not fill-bound. Proposed ticket: LODs for kit wall pieces and props.
4. **Probe fault**: with the shader warm-up's default on this adapter (hold=hidden) render_probe and frame_cost_probe
   measure an EMPTY view (vis_draws 0) for up to 300 s + 120 s; they must wait for ShaderWarmup or refuse. Their fresh data
   folder also lacks cache/spaces (load 305 s -> 32 s with it). Proposed ticket.
5. **Hang**: forest 3162 never finishes building with `--warm-up=off` (two WorkerThreads spinning 10-25 min, main thread
   waiting), cold or warm caches. Proposed FIX ticket; needs a backtrace (ptrace is restricted on the laptop).
6. The user's own starts on the laptop: the warm-up hit its 300 s cap twice.
7. The user's renderer.cfg is not the Laptop preset (scale 1.0, tree detail full); REPORT.md item 5 (complete the preset).

## Gate note
On the ThinkPad under load, tests/test_bake_stale.py (132 s alone) and tests/test_quick_gate.py (211 s alone) pass but
exceed py_tests.sh's 300 s per-module limit when six run at once (PYTHON_JOBS=6) under the 13 W cap: the gate then reads
red for code it never touched. `PYTHON_JOBS=2 tools/quick_gate.sh` passed. Proposed: PYTHON_JOBS as a machine.conf key
(2 on the ThinkPad), or the per-module limit scaled by the jobs.

## Worktrees on the ThinkPad (remove after landing)
indemma-dialbudget, indemma-walkcam, indemma-mouselook, indemma-perfdocs. Probe data: storage/perf-laptop-1118/ (laptop only).

## Next on this track
The before/after numbers for FEAT.300 once the probes see the world (finding 4); kit-wall/prop LODs (finding 3);
FEAT.309's settings group (point 2); FEAT.307's open questions after the user tries it.
