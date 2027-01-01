---
id: "FEAT.947"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Godot 4.8 port"
verification: {"scenario": "tools/quick_gate.sh --landing passes, native GDExtensions (band_body, mumecore_godot) load, and exported build runs cleanly on Godot 4.8-stable"}
topic_plan: "self"
fast_check: "Headless import, smoke suite, typing warnings, and native extension load check on Godot 4.8-stable"
deep_check: "Exported build check, water depth/transparent pass visual check, and pipeline cache/exit check on Godot 4.8-stable"
implementers: ["Godot 4.8 port"]
stage: "in-progress"
branch: "trial/godot-4.8"
worktree: "mume3d-godot-4.8"
stage_note: "Experimental branch and worktree ready for Godot 4.8 port"
assignment: {"session": "Godot 4.8 port", "name": "Godot 4.8 port", "machine": "archalpha", "worktree": "mume3d-godot-4.8", "branch": "trial/godot-4.8", "started": "2027-01-01T20:06:32Z"}
---

# FEAT.947 — Port Indemma from Godot 4.7.2 to Godot 4.8
## Goal and scope

Request: The user, 2027-01-01: "See whats new, how to port, what can we use, what does it bring?" -> "Open a ticket, start experimental branch / worktree"
Outcome: Baseline port of Indemma from Godot 4.7.2 to Godot 4.8-stable (released 2026-12-10) on experimental branch `trial/godot-4.8` (worktree `mume3d-godot-4.8`), with all tests, native GDExtensions, shaders, and release/CI tooling working cleanly. Adopting optional new 4.8 features (native texture mip-level streaming, alpha-test mip coverage, Compatibility decals, contact shadows, multi-bounce AO, Trail3D, auto-sizing labels, UI theme sounds, fuzzy search, retiring `script_keeper.gd`) goes into separate follow-up tickets after the baseline port is verified.
Depends on: none
Constraints: Python world bake must not need to rerun for the baseline engine port; no absolute paths or machine names in committed files; Forward+, Mobile, and Compatibility renderers all stay supported.

Fact and owner: none (engine version pin and tooling/CI migration)

## Acceptance

- `project.godot`, runner/tooling scripts (`tools/lib/machine.sh`, `run.sh`, `tools/test_cache.py`, `tools/export_bench.sh`, `tools/land_drawn_timing.py`), CI/release scripts (`.github/workflows/release.yml`, `tools/release/macapp/launcher_app.py`, `tools/release/macos/loadcheck.sh`, `tools/release/credits.py`), Docker image (`tools/image/Dockerfile`, `tools/image/NOTICE.md`), and docs (`AGENTS.md`, `docs/setup.md`, `docs/current/gdscript-style.md`) target Godot 4.8-stable cleanly.
- Headless `--import` and `tools/quick_gate.sh --landing` pass on Godot 4.8-stable with zero new GDScript `standalone_expression` warnings or typing regressions.
- Both native GDExtensions (`band_body` and `mumecore_godot`) load and pass their tests on Godot 4.8-stable without GH-122751 member-shadowing errors.
- Water shaders sampling `hint_depth_texture` render without depth/refraction regressions after 4.8's `access_resolved_depth` change, and built-in `Alt+Enter` fullscreen toggle (`ui_toggle_fullscreen`) behavior is explicitly decided/configured.
- 4.7.2 workarounds (`pipeline_cache_check.py`, `quit_exit.gd`, `run.sh` quit hang, `script_keeper.gd`, `imported_source.gd`, `packer.py` PCK format) are verified on 4.8-stable and either confirmed working or documented for follow-up cleanup.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

- 2027-01-01: Audited official Godot 4.8 release notes and 4.7 -> 4.8 migration guide against `mume3d`.
  - No hits for `.NET 10` (no C#), `GDScriptTextDocument` stubs, `Node3D._enter_world`/`_exit_world`, `ClassDB.can_instantiate` on global scripts, or 3-arg `Image.compress`.
  - `godot-cpp` latest tag is `10.0.1-stable` (4.7 API, forward-compatible with 4.8 via `compatibility_minimum = "4.7"`).
  - Follow-up 4.8 opportunities after baseline port: Compatibility `Decal` support (`cave_wall_art.gd`), native texture mip-level streaming vs `texture_stream.gd`, import alpha-test mip coverage vs `cutout_mips.gd`, retiring `script_keeper.gd` under 4.8 multi-pass GDScript shutdown, screen-space contact shadows, multi-bounce AO, sky-reflection fog, `Trail3D`, auto-resizing `Label`/`RichTextLabel` fonts, theme UI sounds, fuzzy search API, `BoneSpaceAdjuster3D`.

## Handoff / resume

Updated: 2027-01-01 21:05 CET
Commit: trial/godot-4.8 @ 0821cb0411 (clean branch from origin/main)
Implemented: Ticket created and experimental worktree `mume3d-godot-4.8` prepared.
Validation: Not yet run (needs Godot 4.8-stable binary installed on the test machine).
Next action: Install Godot 4.8-stable + export templates, then update version pins and run headless import + gate in `mume3d-godot-4.8`.
Blockers / unverified: Godot 4.8-stable binary not yet installed in `~/.local/share/` on this machine.
