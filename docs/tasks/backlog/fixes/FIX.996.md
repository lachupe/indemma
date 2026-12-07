---
id: "FIX.996"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.996 — macOS Intel release crashes at start-up in the shader warm-up (SIGILL, MoltenVK pipeline compile), MacBook Pro Radeon Pro 5300M
## Goal and scope

The macOS release (Intel Mac) crashes at start-up. A tester (2026-12-08) sent a macOS crash report: SIGILL (`ud2`, trap number 6) on the main thread in the game's own engine code; a worker thread sits in `vkCreateGraphicsPipelines` (MoltenVK pipeline compile), the others wait on a lock. That is the shader warm-up (`ShaderWarmup`, begun in `StartupWatch.begin_warmup()`).

Machine: MacBook Pro with a Radeon Pro 5300M, 16 GB, macOS 14.7.1, Intel x86-64 native build (`godot_macos_release`), `libmumecore_godot.dylib` loaded. The Mac has two adapters (an Intel integrated GPU beside the Radeon, the user, 2026-12-08), which the report does not say apart: which one the engine opened is unknown. `RendererChoice` decides per adapter (Mobile on an integrated GPU, Forward+ on a discrete one), so on this Mac the choice, the renderer file and the warm-up's per-device records may belong to a different adapter than the one that renders; Mobile and Compatibility were not tried. The binary has no symbols, so the trapping line (a `CRASH` macro, source line 0xcc4) is not named; no Godot log was sent.

Goal: the game starts on this Mac, by (a) naming the failing call (the log, or an unstripped build) and fixing it, (b) a renderer that is safe on this GPU class by default, (c) a crash at start-up making the next start take the safe renderer, and (d) a way to choose the renderer in the launcher (below).

Fact and owner: renderer choice per adapter, `RendererChoice` (`src/runtime/render/renderer_choice.gd`); launcher start in `src/runtime/launcher/launcher_run.gd` (the launcher itself runs Compatibility).

## Acceptance

- The game logs which adapter the engine opened and which `RendererChoice` judged, and they agree on a two-adapter Mac.
- The tester's Mac starts to the map with Auto, and with Forward+ and Mobile chosen by hand.
- A start that crashes before the first frame is not repeated on the same renderer.
- A failed pipeline compile in the warm-up is reported and skipped, never a trap.

## Validation

Needs the tester's Mac (or any Intel Mac with a discrete AMD GPU). Ask for: which adapter the log names, the game's log of the crashed run, About This Mac, and a retry with `renderer/rendering_method` set to `mobile`, then `gl_compatibility`, in the game's `renderer.cfg`. Not testable on the test machine (Linux).

## Decisions and evidence

- The launcher does not offer a renderer choice today: `launcher_run.gd` starts the game "as it is today" and runs only itself on Compatibility. The Graphics dialog needs a started game, so a start-up crash cannot be worked around from inside the game. Wanted: a launcher setting (Auto, Forward+, Mobile, Compatibility) that writes the game's `renderer.cfg` before the start.
- Crash report: kept by the user (Downloads, "Indemma Crash report.rtf", 2026-12-08).
