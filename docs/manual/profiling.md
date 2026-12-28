---
status: current
checked: 2026-11-27
---
# Profiling: Tracy, perf_quick, gdlint, ruff

Commands for finding where the time goes. The long, comparable load tour is [tools/perf_tour.sh](../../tools/perf_tour.sh)
(PERF.1, its table in `docs/perf/tour-results.md`); the one-line probes are in [store-and-machine.md](store-and-machine.md#godot_slotsh-and-runsh).
Every Godot here runs through `tools/godot_slot.sh`, off screen. Tracy's viewer is the one window, and it runs on the
user's machine only if the user opens it.

## perf_quick.sh (a short measurement, safe on the edit machine)

**For**: a quick number for one place or scene before and after a change: one Godot, a few seconds, Godot's own
`--print-fps` and `--gpu-profile`, and a summary.

```
tools/perf_quick.sh --room=117089                          # the Old East Road in Bree, 20 s, mobile 1280x720, off screen
tools/perf_quick.sh --room=2450 --seconds=10 --label=bagend-before
tools/perf_quick.sh --scene=res://scenes/world.tscn --seconds=15
tools/perf_quick.sh --headless --room=117089               # the scripts' cost only: nothing drawn, no GPU numbers
```

**See**: `print-fps: N samples; second half mean ...`, `gpu-profile:` each render pass's mean ms over the second half
(tools/perf_quick_summary.py), the probe's frame lines (`PERF ...settled...`, `render_start_frame_ms_p90`; for a scene one
`PERFQ frames=... p95_ms=... over50=...` line), all in `<storage>/perf/quick/<date>-<label>-<host>/summary.txt` beside
`godot.log` and `gpu.csv`. Exit 75: a landing package runs on this machine; other jobs only bring a WARN line naming them,
since they share the machine with the numbers. **Traps**: `--seconds` is 1 to 120 and counts the measuring; `--room` loads
the whole map first (most of a minute on the test machine). For long runs use perf_tour.sh. The test machine's Xvfb caps near 50 fps (PERF.1), so its fps says little; its frame-time tail and the GPU table still
compare. The first run on a machine compiles the shaders (a cold start): run twice and compare the second.

**The tour's flags**: `--mode=gpu` (the deciding one) draws with a real renderer off screen (tools/headless_gpu_run.sh
picks the GPU and the display); `--mode=headless` draws nothing and measures the scripts alone. `--display=window` opens a
full-screen window on the caller's desktop, the way the game is played: it shows on the user's screen, so **only with
their yes** (the test machine's PERF runs use it, since Xvfb caps it near 50 fps). `--preset` writes the preset into the
tour's own `user://` (default laptop; run the machine's own). `--legs=a,b` picks legs; `--no-table` checks the run
without adding rows. `--cold` empties the tour's caches first. Raw runs: `<storage>/perf/tour/runs/`. Exit 75: a
recorded job runs on this machine, or no Godot slot.

**Comparing two commits** (the perf train of 2026-11-27/28, PERF.45/46): `tools/perf_tour.sh` draws with the **Mobile**
renderer unless given `--method=forward_plus`, so Forward+-only rows (SSAO, SSIL, SDFGI) measure nothing without it; pick the
renderer on purpose. A landing's "before" is main at the previous line of `.git/landing.log`, never `SHA^` (a landing's last
commits are its CHANGELOG commits, whose parent already holds the change). perf_tour refuses while a `tools/job.sh` job runs;
run it detached (`setsid`), stop it with `kill -- -PGID`, and look for orphaned `headless_gpu_run` groups afterwards.

## Tracy (zones in the stutter paths)

**What**: [Tracy](https://github.com/wolfpld/tracy) 0.15.0 (BSD 3-clause), a frame profiler with a timeline. Our own small
GDExtension, `native/tracy/` (`MumeTracy`), carries Tracy's client; `Prof` (`src/shared/core/prof.gd`) is the one GDScript
entry. Chosen over a Godot build with `profiler=tracy` (Godot 4.5+): that client is linked statically into the engine, so
neither GDScript nor our C++ extensions can add zones to it (godot#121088 is a draft to change that), and it means building
and keeping our own engine. The extension is a developer build only: not in `tools/build_native.sh`, the native cache or the
export; nothing loads it unless the process starts with `INDEMMA_TRACY=1`. Off, each `Prof` call is one check.

**Zones**: every `FrameBudget` scope (the per-frame owners: `side_draw`, `land`, `surround`, `crowd`, `doors`, ...), the map
load's stages (`load.map`, `load.overlay`, `load.land`, ... from `LayoutPipeline`, in the game and in the bake's Godot steps,
and `map_load` around the game's whole loader thread), `terrain.configure`, `terrain.build_rings`, `terrain.update_mask`,
`terrain.build_mask_base`, `terrain.show_settled`, `terrain.ring0_cut`, and the edge bake's `bake.edge_table` and `bake.edge_facts`. `StartupMonitor`'s steps show as messages
on the timeline. A frame mark ends each SceneTree frame. The Python bake stages have no zones (Tracy here is for Godot code;
their timings are in the bake's own log).

**Add a zone**: `Prof.begin("area.what")` ... `Prof.end("area.what")`. An end closes the innermost open zone of that name
and any zone left open inside it, so an early return between them does not break the nesting; an end with no open zone
of its name does nothing.

### Build (once per machine, on the test machine)

```
tools/build_tracy.sh --tools      # tracy-capture and tracy-csvexport into <storage>/tools/tracy-v0.15.0/bin
tools/build_tracy.sh              # this checkout's native/tracy/bin/libmume_tracy.so
```

### Capture a run on the test machine (no viewer)

```
tools/tracy_capture.sh --label=load --seconds=240 -- --headless --script tools/perf_probe.gd -- --map="$(tools/store_paths.py map)" --load --steps=20 --fps=60
```

`tracy-capture` listens on 127.0.0.1 (`--port`, default 8187), the game runs with `INDEMMA_TRACY=1 TRACY_PORT=... TRACY_NO_EXIT=1`
through a slot, the trace is saved and its zones printed by total time. Output: `<storage>/perf/tracy/<date>-<label>/`
(`capture.tracy`, `zones.csv`, `godot.log`). The client keeps every event from its start until a capture or viewer takes
them (built without `TRACY_ON_DEMAND`, which dropped the load's first zones), so a profiled run nobody connects to grows
in memory: connect, or leave `INDEMMA_TRACY` unset. Off screen with a GPU: put
`tools/headless_gpu_run.sh ... --` (as `tools/perf_quick.sh` does) in place of `--headless`.

### Look at it on the user's machine

The viewer must be Tracy 0.15.0 too (the protocol changes between versions): build `tracy-profiler` from the same tag
(`cmake -B profiler/build -S profiler -DCMAKE_BUILD_TYPE=Release`; on X11 add `-DLEGACY=1`) or take a 0.15.0 package.

- A saved trace: copy `capture.tracy` from the test machine and open it (`tracy-profiler capture.tracy`).
- Live: the game on the test machine listens on its `TRACY_PORT` on every interface; do not open that to the network,
  tunnel it. On the user's machine `ssh -N -L 8187:127.0.0.1:8187 "$TEST_HOST"` (`tools/machine.sh --show`), start the
  game on the test machine with `INDEMMA_TRACY=1 TRACY_PORT=8187`
  (and `TRACY_NO_EXIT=1` to keep its last frames until the viewer took them), then in the viewer connect to `127.0.0.1:8187`.

**Traps**: two runs on one port at once: the second client cannot listen; give each its own `--port`. A capture that cannot
connect holds the game at exit (`TRACY_NO_EXIT`); tracy_capture.sh's timeout ends it. The trace's zone names are strings
made per call (`___tracy_alloc_srcloc_name`), so a profiled frame costs a little more than an unprofiled one.

## gdlint and gdformat (in the quick gate)

**For**: GDScript lint without Godot, so it runs anywhere, the edit machine included. `tools/quick_gate.sh` runs it on the
branch's changed `.gd` files: `quick_gate: gdlint: N scripts, nothing new` or `FAILED` with the new findings. The rules are
in `gdlintrc` (matched to our style: long lines to 200, definition order and method counts off, our trailing-underscore
names allowed); `tools/gdlint_baseline.json` holds the findings of 2026-11-27 per script and rule (517, of which 9
scripts gdtoolkit's parser cannot read: it lags Godot 4.7's grammar). Only findings above the baseline fail.

```
tools/dev_venv.sh                                 # once per machine: gdtoolkit (tools/requirements-dev.txt) into <storage>/tools/dev-venv
python3 tools/gdlint_check.py check src/runtime/world/side_draw.gd    # one script against the baseline
python3 tools/gdlint_check.py check               # the whole tree (about a minute)
python3 tools/gdlint_check.py prune               # after fixing findings: lower the baseline to today's counts
python3 tools/gdlint_check.py format FILE.gd      # gdformat --check: a report, never a failure
```

**Traps**: not installed, the gate says `gdlint: WARN: not installed` and passes. Ubuntu's Python has no `venv` without
`python3-venv` (sudo); until then copy the venv from a machine with the same Python. The baseline
is a ratchet: `prune` lowers it; `baseline` (take it again) is for a gdtoolkit upgrade and needs the user's word. gdformat
stays a report: reformatting the tree would conflict with every open branch.

## ruff (in the quick gate)

**For**: Python lint, the same way as gdlint. `tools/quick_gate.sh` runs it on the branch's changed `.py` files (all of
them when `ruff.toml`, `tools/ruff_check.py`, `tools/lint_baseline.py`, `tools/requirements-dev.txt` or the baseline
changed): `quick_gate: ruff: N
scripts, nothing new` or `FAILED` with the new findings and their lines. The rules are in `ruff.toml` (E, F, W, I, B, UP,
SIM, RUF, PT, matched to our style: lines to 200, unittest asserts, `sys.path` before imports, one-line statements,
%-formatting allowed); `tools/ruff_baseline.json` holds the findings of 2026-12-21 per script and rule (4443 in 1220
scripts). Only findings above the baseline fail; long lines (E501) only warn. The baseline logic is shared with gdlint
(`tools/lint_baseline.py`).

```
tools/dev_venv.sh                                 # once per machine: ruff (tools/requirements-dev.txt) into <storage>/tools/dev-venv
python3 tools/ruff_check.py check bake/needs.py   # one script against the baseline
python3 tools/ruff_check.py check                 # the whole tree (under a second)
python3 tools/ruff_check.py prune                 # after fixing findings: lower the baseline to today's counts
python3 tools/ruff_check.py format FILE.py        # ruff format --check: a report, never a failure
```

**Traps**: not installed, the gate says `ruff: WARN: not installed` and passes. ruff is pinned: an upgrade changes what
it finds, so it comes with a new take (`baseline`, the user's word). Fix a finding rather than adding `# noqa` (no
comments in code); `ruff format` stays a report for the same reason as gdformat. A type checker is a later ticket.

## GPU profiling during play

In the launcher, open **Tools → Profile GPU on next Play** and start the game. A fresh launcher starts with
profiling off. For a direct Godot run put `--gpu-profile` before the engine's `--` separator and
`--gpu-telemetry` after it. Use a renderer that supports GPU timestamps, such as Forward+ with Vulkan.

The timestamped `user://logs/indemma-*.log` holds Godot's `GPU PROFILE` tables and `GPU TELEMETRY` readings.
On NVIDIA systems with nvidia-smi, one monitor asks for graphics and memory clocks in MHz, GPU utilization
in percent, board power in watts, temperature in Celsius and used video memory in MiB every two seconds.
Readings cover the whole device and include its name and index. Unsupported readings are null. Missing
monitor support leaves pass profiling available. Profiling adds work and log traffic. Leave it off for ordinary play.

Keep the camera fixed for at least 30 seconds in the slow scene. Save the game log together with
`frames.history.jsonl`, which records the room, camera, scale, frame rate and renderer state. For a scaling
test change just the render scale, wait for the picture to settle, repeat the sample, then restore the original
scale and measure again. Compare the same pass across intervals. At 50% scale the 3D image has one quarter
as many pixels. Some passes use fixed-size buffers or run at display resolution.

To summarize a game interval, use the local timestamps printed at the start of the log lines. The start is
inclusive and the end exclusive. Without a range the tool uses the full timestamped game log. Raw quick-probe
output keeps its second-half convention.

```sh
python3 tools/perf_quick_summary.py GAME.log --start 2026-12-20T12:53:53 --end 2026-12-20T12:54:53
```

Godot reports interval averages for the printed passes and an individual frame time in each table header.
Small passes can be omitted. The sum of the pass rows can therefore differ from the header and from the
root viewport measurement. Keep CPU and GPU timelines separate because the work overlaps.
