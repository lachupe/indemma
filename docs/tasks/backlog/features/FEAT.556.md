---
id: "FEAT.556"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "claude/youthful-napier-987721"
---

# FEAT.556 — A Minimum graphics preset, applied before the first start on fragile adapters (the Mac with a Radeon Pro first)
## Goal and scope

The user, 2026-12-08, on the Mac that crashes (FIX.996): "we probably should turn off everything in graphics. everything we can." A fourth preset, Minimum, beside Laptop, Balanced and Full (`GraphicsSettings.PRESETS`), that switches off every row that can be switched off, and the settings the presets do not reach today, so that the game starts on an old or fragile GPU:

- the renderer (Mobile, or Compatibility where Mobile also fails), and the warm-up (`--warm-up=off` as a setting, not only a flag);
- the land: `land_detail` off (no land bake), the land light plain;
- every row of the existing presets at its lowest: render scale (0.5 or lower), frame cap 30, sun shadow off, props near, trees light, tree shadows off, fine off, water plain, clouds flat or none, cascades the least, and the rows no preset sets today ("in no preset" rows of `graphics_settings.gd`) that cost the GPU.

Applied BEFORE the first start, because a start that dies never reaches the dialog: written into `renderer.cfg` (a) automatically on adapters known to be fragile (RendererChoice already decides per adapter; the Radeon Pro 5300M on macOS is the first), (b) by a choice in the launcher (FIX.996 asks for a renderer choice there), (c) after a start that died before the first frame, instead of repeating the same settings. A player can raise any row afterwards; the dialog names the preset the rows match, or Custom.

Which rows really matter on the Mac is not yet known (FIX.996: Mobile with `--warm-up=off` and `land_detail="off"` ran; the one-at-a-time tests are pending). The preset starts as "everything off" and is trimmed to what is needed once they are known, never the reverse.

Fact and owner: the graphics rows and their presets, `GraphicsSettings` (`src/runtime/render/graphics_settings.gd`); the renderer per adapter, `RendererChoice`; the launcher start, `src/runtime/launcher/launcher_run.gd`.

## Acceptance

- A start on the tester's Mac with no flags and no file reaches the map and takes input, with Minimum applied by the adapter rule.
- The launcher offers Minimum (and the renderer choice) before a start; a start that died before the first frame comes up on Minimum the next time.
- Every row Minimum sets is a real setting the dialog shows; a rule test on the preset table (every row present, none above Laptop's cost).

## Validation

Rule tests on the table and the adapter rule; the launcher's tests (stubbed start); a run on the tester's Mac (or an Intel Mac with a Radeon Pro). Not testable on the Linux test machine beyond the rules.

## Decisions and evidence

- Related: FIX.996 (the crash and the evidence), PERF.15 and PERF.38 (the cure at the source: a cheaper land shader and bake), FIX.994 (the readbacks).
- Evidence and the commands to test: FIX.996, "Evidence kept, commands, next tests", and `<keep>/mac-crash-1208/`.
- The planning session for old-GPU hardening (docs/plan/hardening-old-gpus-draft.md, branch docs/hardening-old-gpus; the user, 2026-12-08, "a little consillium") plans the whole old-GPU route; this preset is one step of it and follows its plan.
- The existing Laptop preset (scale 0.7, cap 30, no shadows, land low, flat clouds) is a performance preset applied inside the game; it does not choose the renderer, the warm-up or land off, and it is not applied before a start that dies.
- Piece 1 (2026-12-08, for the delta release; the user's coordinator asked for it before the launcher panel): the Minimum preset (also land light Map and barrier detail Light, with the warm-up and the texture rows) and the adapter rule, `AdapterRule` and `data/render/adapter_rules.json`, written through `RendererChoice` and `GraphicsSettings` before the first start; first row AMD Radeon Pro 5300M on macOS, Minimum on Mobile. Decisions: the table is keyed by adapter name (substring) and OS; the rule writes once and marks `[indemma] adapter_rule`; it never writes over a player's choice (a fixed renderer in Game > Renderer, a renderer the file names other than Auto's, a preset row, a frame cap or render scale not written by the game itself); the tester's off switch is `adapter_rule = "off"` under `[indemma]` in `user://renderer.cfg` (documented in docs/renderer-choice.md). The saved Game > Renderer setting stays Auto: a later start holds the rule's renderer while the file still names it. Tests: tests/adapter_rule_smoke.gd, tests/graphics_settings_smoke.gd. The launcher panel is piece 2 (branch wip/feat-556-launcher-panel, untested).
- Piece 2 (2026-12-08, branch claude/feat-556-safe-start, stacked on piece 1): the safe start, `SafeStart` (src/runtime/render/safe_start.gd), called from `RendererChoice.check_at_start()` after the adapter rule. A start that died before it settled comes up one step safer: the Minimum preset on the same renderer, then Mobile, then Compatibility (final); one step per death, never a loop, never back up by itself. Death record: the warm-up sentinel's `user://warm_up.pending`, now standing over the whole start (written as the load begins, cleared only once the start is stable: at least 30 s after loading finished and the land bake idle or absent, at the latest 180 s after loading (the coordinator, 2026-12-08: the Mac died after loading, in the land bake and room building), `pass: false` outside the pass so the warm-up does not count it); `renderer.cfg.failed` is not read (only run.sh writes it). The step is kept as `[indemma] safe_start_step`; rows are written only after a recorded death; `safe_start = "off"` under `[indemma]` turns it off. One line in the log and a flash says why. Table and rules: docs/renderer-choice.md, "The safe start". Test: tests/safe_start_smoke.gd. Not testable on Linux beyond the rules.
- Piece 3 (2026-12-08, branch claude/youthful-napier-987721): the launcher's Graphics panel, `LauncherGraphics`, pre-selecting through `AdapterRule.settle` and `SafeStart.settle` on a scratch copy of the file and writing through `RendererChoice` and `GraphicsSettings` only. The sentinel's readers moved from `ShaderWarmup` to `SafeStart` (`record`, `verdicts`) so the launcher's export stays small. The architecture allowlist entry that lets the launcher name the render owners (`upward_edge` for `src/runtime/launcher/launcher_graphics.gd`) is the user's call, recorded below. Not run on a Mac; the panel's look is to be pictured on arch.
- The user, 2026-12-09, asked "Allow the launcher's 4 upward calls in the architecture allowlist?": "Yes, allow them". This covers `tests/architecture_allowlist.json`: `upward_edge` 4 for `src/runtime/launcher/launcher_graphics.gd` and its frame-read exception. On branch claude/youthful-napier-987721 the file holds one count, `counts.upward_edge` for `launcher_graphics.gd` (4), and its one-line why under `reasons.upward_edge`; `reasons` is not a list of exceptions (the smoke does not read it), it only says why a count stays; no frame-read count was added.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: on main: piece 1 the Minimum preset and the adapter rule (nb1207p), piece 2 the safe start after a death (nb1207q), piece 3 the launcher's Graphics panel (nb1207x)
Implemented: all three pieces
Validation: the rule tests on the preset table and the adapter rule, the launcher's tests
Next action: the tester's Mac on the release of 2026-12-09 evening (the list is in FIX.996, "Proof on the Mac"): acceptance line 1
Blockers / unverified: the Mac. Open with the user (hardening plan, decision 2): the preset on an adapter we do not know
