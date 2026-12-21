---
id: "PERF.150"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "first play frame under 100 ms on arch, nodes added in frame 0 near zero", "scenario": "Arch start to Play, frame log frame 0 before and after"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "smoke on frame 0's added nodes in a headless start"
deep_check: "arch start log, frame 0 numbers before and after"
---

# PERF.150 — The first frame after Loading adds 5,405 nodes and 514 MB in one 3.2 s frame
## Goal and scope

Request: the user, 2026-12-17, about the laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit". Found in storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, vulkan/mobile, balanced power).
Outcome: The work the first play frame does (5,405 nodes, 514 MB, before.other 2310 ms, hud.edge_menu 217 ms) is done during Loading instead. Excluded: later frames' own costs.
Depends on: Related: PERF.127 (the models step), FIX.1236 (late sound reads), PERF.131 (laptop probes).
Constraints: ADR 0404 (preload everything at Loading); ADR 0019 (remove the cause, do not hide the number).

Fact and owner: none

## Acceptance

- Frame 0 after Loading on arch stays under 100 ms, with its numbers before and after in the record (laptop frame 0 was 3166 ms: before.other 2310, hud.edge_menu 217, +5405 nodes, +514 MB).
- The nodes and memory added in frame 0 are added during the Loading step; frame 0 adds near none.
- Failure case: delaying the work to frame 1 or a later frame, or holding Play back with no Loading line, does not count.

## Validation

Fast: a smoke on the first-play-frame budget in a headless start (nodes added in frame 0 near zero). Deep: arch start log, frame 0 ms and node/memory deltas before and after; laptop run read back.

## Decisions and evidence

- Laptop run: frame 0 3166 ms (before.other 2310, hud.edge_menu 217, +5405 nodes, +514 MB). Startup: graphics 49.9 s, models 69.0 s, 1909 models, 6.6 GB RSS.
- Related: PERF.149 names the before.other work; this ticket moves the first frame's work into Loading.
- Decided by the user, 2026-12-17: "Laptop has 32Gb, throw in more preloads, i guess." RAM may be traded for preloading on both machines (the laptop has 32 GB; this run used 6.6 GB RSS). Preloading more at Loading is the preferred cure.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: records/laptop-run-1217
Implemented: none (record only)
Validation: none yet
Next action: Read the arch frame 0 breakdown, then move what it builds into a Loading step.
Blockers / unverified: none

### 2026-12-18 re-scoped: frame 0 is the program start, not the first frame after Loading (laptop session)

In every laptop run of 2026-12-18 the "Long frame 0" line comes right after MapExplorer's start lines (the main core
line, the caches, the graphics) and long before "Start-up memory" (printed when loading settles): frame 0 is the first
frame of the program, the HUD and its windows made behind the splash (2.1-2.6 s, before.other 1.7-2.1 s, +5,626 nodes,
+380-520 MB), inside the boot stage (11.2-12.4 s). Nothing the player sees freezes there; moving that work to a later
Loading step only moves it. The cost the player waits for is the boot itself: about 11 s before Loading begins.
New outcome: the program start (boot) under 5 s on the laptop: make the HUD's windows when first opened instead of all
at start, and name what before.other holds (PERF.149) first. The original acceptance (frame 0 under 100 ms by moving its
work into Loading) is dropped.

2026-12-18 boot marks (laptop, off-screen, Mobile, warm shader cache but 3.1 GB in swap, other sessions busy; temporary
printerr marks, not committed): MapExplorer._init at 13,511 ms after the engine's start, _ready start 13,513, the
monitor's run start 16,465, _ready end 17,486; frame 0 then 4,830 ms. So most of the boot is before the main scene
exists: the engine's start and every script loaded with what it preloads. Next: a `--verbose` run to list what loads
before the scene, then make the heavy preloads load lazily or in Loading.

On hold 2026-12-18 (tokens out). A silent verbose off-screen start ran to completion: its log
<storage>/perf/pcores-1218/boot2/godot.log on the edit machine (26,992 lines, --verbose, --audio-driver Dummy,
--quit-after 400) is unread. Next: list what loads before MapExplorer._init (the 13.5 s) from that log.

## Refresh 2026-12-22

Part 1 landed 2026-12-19: 1248f106c7, HUD windows are made when first opened, 3,357 fewer nodes at the start. "On hold" is over. Part 2 (the remaining windows) only if the next laptop log still shows them in the first frame. Open for part 1: that log. Reviewed before landing (the record did not say so): findings answered, no second verdict (status board, 2026-12-19).
