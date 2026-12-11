---
id: "FIX.557"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.557 — Forest 3162 never finishes building with the warm-up off
## Goal and scope

Laptop perf report 2026-11-18, finding 5: forest 3162 never finishes building with `--warm-up=off`: two WorkerThreads
spin 10-25 min while the main thread waits, cold or warm caches. Needs a backtrace (ptrace is restricted on the laptop:
take it on arch).

## Acceptance

- 3162 loads with the warm-up off; the cause is removed at its source.

## Arch run, 2026-11-19 (not reproduced)

On arch (RTX 3060 Ti, NVIDIA Vulkan / GL, headless Xvfb) forest 3162 builds and draws in every run with `--warm-up=off`,
cold caches (fresh data and cache folders): frame_cost_probe `--rooms=3162` on Mobile (12 cores; 4 cores with the
laptop's renderer.cfg rows: classic trees, shadows off, land detail low, fine off), render_probe `--mode=igpu` on 2 cores
through Bree, the walk, Hummock Lane and v3_forest, Compatibility on 2 cores, and the laptop's own commit 9824a5b50 on
Mobile: all end in under 4 minutes, no long wait. The same code and data that hung on the ThinkPad loads here, so the
spin is not a lock order or a wait in our tasks that every machine would meet; most likely the Intel driver (Mesa ANV)
compiling pipelines on the pool's threads (Godot 4.7 compiles them there; with the warm-up off every pipeline of the
forest's first view is asked for in one frame) or something else of that machine. No fix guessed.

The backtrace has to come from the ThinkPad. ptrace_scope 1 still lets a process trace its own child, so
`tools/godot_under_gdb.sh` runs Godot as gdb's child and, after GDB_STOP_S seconds, prints every thread's backtrace into
godot.log (tested on arch). The release engine has no symbols, so the frames name libraries: frames in
`libvulkan_intel.so` mean the driver's compiler; only `??` in the engine means our side.

## Handoff / resume

Updated: 2026-11-19 CET
Next action: on the ThinkPad, `GDB_STOP_S=300 tools/godot_slot.sh tools/headless_gpu_run.sh --out=DIR --method=mobile
--timeout=900 --expect=Intel --godot=tools/godot_under_gdb.sh --done='^FC done' -- --script res://tools/frame_cost_probe.gd
-- --map=MAP --rooms=3162 --measure=1 --only=base --warm-up=off`, then read the "GDB thread backtraces" block of
DIR/godot.log (which threads spin, in which library). `perf top -p PID` works there too (Yama does not block perf).

Capture rooms: 3162

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: a thread hang with warm-up off can't be seen in pictures; forest 3162 is drawn here. The view also shows a translucent green box over the square pond and a long dark band across the ground.

Look at: The gdb or perf backtrace run with --warm-up=off at 3162; the translucent box and dark band near 3162.

Pictures:

## Decision 2026-12-11: closed, not reproduced

The user, 2026-12-11 (trackc-decide-1211): close as not reproduced. It did not happen on arch in any run; warm-up off is not a shipped mode and the hang was seen only on the ThinkPad's Intel driver. A new ticket (with `tools/godot_under_gdb.sh` output) if it hangs again.
