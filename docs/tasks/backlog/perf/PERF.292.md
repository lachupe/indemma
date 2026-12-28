---
id: "PERF.292"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "GPU budgets"
verification: {"measurement": "Compare memory targets and actual use on the same route"}
topic_plan: "self"
fast_check: "texture_stream_smoke"
deep_check: "Rendered Mobile route and live GPU sample"
implementers: ["01a2b85e-2842-7393-99ff-124011f30669", "GPU budgets"]
stage: "handed-over"
branch: "perf/adaptive-vram-1228"
worktree: "mume3d-vram-mobile-1227"
stage_note: "229ea933e6 integrates reviewed streaming f58c89ab81. Rented gate passed 272 s and local handover passed. Prior hold lifted by Improvement d1989f6a8f89. Full repeat completed, cause unknown. Minimum repeated steps within baseline spread. Hardware verification outstanding."
assignment: {"session": "01a2b85e-2842-7393-99ff-124011f30669", "name": "GPU budgets", "machine": "archalpha", "worktree": "mume3d-vram-mobile-1227", "branch": "perf/adaptive-vram-1228", "started": "2026-12-28T00:33:32Z"}
---

# PERF.292 — Adapt texture residency to the active GPU and share headroom across categories
## Goal and scope

The user, 2026-12-28

Let's go ahead with adaptive VRAM budgets based on the actual card and available memory, with flexible budgets per category. Please align with the other session and keep visible characters at Medium.

I guess we need to know what the max required ram for some categories is? Or we just really dynamically adapt?

Also, will it work well with the embedded cards?
What if we have 16gb and embedded card? We need to balance ram as well then?
32 gb total and 10 gb free? etc

Depends on PERF.278. Keep ADR 0469 preload and ADR 0573 character priority. Fact model.texture_stream.

## Acceptance

- Scale the target with active card capacity and current headroom. Fall back safely on missing readings. Let scenery borrow unused space and yield to visible Medium characters and growing buffer and render allocations.
- On integrated systems use available host RAM and protect the room cache low water mark. Exercise 16 GiB and 32 GiB with 10 GiB available. Keep CPU images for restoration without late model reads.

- Use the existing Auto table for device generation, dedicated capacity, threads and RAM. Preserve manual choices and handle a different active adapter. Temporary preparation recommendations must recover.
- Recalculate room capacity from available RAM and headroom, allow growth above 8 GiB and shrink under pressure. Track cost drivers for every preset and lighting row and mark unavailable measurements.

## Validation

Check texture_stream_smoke, start_pick_smoke, launcher_graphics_smoke, graphics_settings_smoke, frame_cache_smoke and rendered Mobile measurements with active budget and actor detail. Compare constrained and recovered memory. Actual 4 GB and integrated hardware remain required for a hardware support claim.

## Decisions and evidence

Use live demand and headroom for categories, with measured peaks to verify. The subsequent cache decision in ADR 0575 replaces fixed room limits with a live RAM share. Preset texture caps and geometry stay unchanged.

## Handoff / resume

Separate follow-up to perf/278-texture-land.

## Auto settings

User 2026-12-28 on the Auto rule: “up to you. I do not think i properly understand the question. Preset for 4gb? Depends on the card a bit, right? dedicated 1070 with 4 (if it had 4) likely is better then some 10 yo mobile radeon with weak processor and low ram.” Delegated choice. Extend the existing heuristic table with verified dedicated capacity and CPU threads. Keep family exceptions, RAM checks and manual choices. Keep changing readings for live budgets. Disk type and capacity do not predict frame cost.

## Limits and evidence

User 2026-12-28: “I guess I would always start with full everything, no limit caches and narrow down by throwing in facts” and “Yes, let available RAM and explicit user limits decide” for room caches exceeding 8 GB. Supersedes ADR 0469 fixed cache ceiling. “Each feature, each toggle should have its requirements and limitations known. Like high textures, requires 100Mb VRAM extra.” Track verified costs and formulas, avoid assuming illustrative numbers.

## Temporary borrowing

User 2026-12-28 on headroom and swap asked whether the 4.2 GiB and 2.1 GiB starting allocations are too strict. Allow rooms to borrow up to a further quarter of sustained surplus as they fill. Use present availability and swap pressure, never count swap as available RAM. Simulated 32 GiB with 10 GiB available initially permits up to 6.3 GiB of rooms as they fill if other demand stays level.

## Rendered evidence

c4aa8a0b61 on rented 9950x, 7/7 focused checks passed uncached (run 022748-2529445). Mobile Full 1280x800 offline 5-step route run 025616-3068331. Godot peak 2795 MiB, Vulkan sample 2994 MiB process usage (16 GiB class, not the laptop). Buffers 1805 MiB, base textures 855 MiB. Visible player 256 to 2048 in one frame, worst streaming tick 3596 us. Forcing target zero evicted 28 scenery entries, 31.18 MiB to zero and resumed, character detail stayed 3.25 MiB. No model reads after Play. Four late steps, worst 1076 ms, no claim of stall-free movement or 4 GiB hardware guarantee. Awaiting parent PERF.278.

## Handoff / resume

Pushed verified 0044ee38760108aee35d57b5e646e9fc77cad536 merging nb4. Arch gate 10/10 passed 210 s indemma-gate-3098728. Handover check passed after store refresh. HOLD per dedfdb2e20ef, parent PERF.278 pending Full hang and timings, coordinator informed. Await final streaming SHA before handover. If changed integrate and gate new tip. Contains perf/vram-mobile-1227.
