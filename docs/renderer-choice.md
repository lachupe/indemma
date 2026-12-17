# Automatic renderer choice: Mobile on integrated GPUs (Opus adviser, 2026-09-30)

Decision (the user): Mobile on an integrated GPU, Forward+ on a discrete one, with a user override. Since FEAT.573
(ADR 0298) the choice by the adapter's type below is one row of a table: see "The first start's pick" on this page.

Mechanism (checked against 4.7.2 source): project.godot `[application] config/project_settings_override="user://renderer.cfg"`.
ProjectSettings::setup() loads it after project.godot and override.cfg (core/config/project_settings.cpp:870-880);
main.cpp reads the method later (:2653). Official templates build with OVERRIDE_ENABLED; the editor ignores it; a
command-line --rendering-method still wins; the `.web` key still wins on the web.
Rejected: override.cfg (res:// read-only in exports, dirties git, applies to all worktrees), custom feature tags
(export time only), run.sh with lspci/vulkaninfo (can't know Godot's Vulkan device; no exports).

Device choice (rendering_device.cpp:102, :8336-8360): Forward+ and Mobile share RenderingDevice::initialize; among
devices that can present, discrete beats integrated; --gpu-index overrides. So the adapter seen under Forward+ is the
one Mobile gets. Under Compatibility `get_video_adapter_type()` returns DEVICE_TYPE_OTHER (gles3 utilities.cpp:462):
decide nothing on the OpenGL fallback.
Trap: --path, --gpu-index, --display-driver, --rendering-* are consumed by main.cpp and missing from
OS.get_cmdline_args(); a self-restart from those args loses them.

New src/runtime/render/renderer_choice.gd (class_name RendererChoice):
```gdscript
const CFG := "user://renderer.cfg"
const METHODS := ["forward_plus", "mobile", "gl_compatibility"]
static func wanted(choice: String, adapter: int) -> String:
	if choice in METHODS: return choice
	if adapter == RenderingDevice.DEVICE_TYPE_OTHER: return ""
	return "mobile" if adapter in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU] else "forward_plus"
static func write(method: String) -> bool:   # save, then read back
static func needs_restart(want, running, configured, restarted) -> bool:
	return want != "" and want != running and running == configured and not restarted
```
Hook in map_explorer.gd inside `if auto_load:` right after the settings load (~402, before begin_load ~408):
choice from settings ("renderer", default "auto"); only when persist_settings, not headless, not web; want =
wanted(choice, RenderingServer.get_video_adapter_type()); running = get_current_rendering_method(); configured =
ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"); restarted = env INDEMMA_RESTARTED
== "1" or "--renderer-restarted" in user args. If needs_restart and write(want): notice "Restarting with the %s
renderer (%s)", two frames, then quit with INDEMMA_RELAUNCH_CODE (run.sh relaunches), or with code 0 (export/bare
binary) OS.set_restart_on_exit(true, args [+ --path res:// globalized when not a template] + "--" + user args +
"--renderer-restarted"). Show it in the StartupMonitor as a "renderer" row.
Menu: saved_settings() gets "renderer"; Game menu Auto / Forward+ / Mobile / Compatibility; a fixed choice writes
renderer.cfg and says "Applies on restart"; Auto decides at the next start (self-correcting after hardware change).
run.sh, for the game only (not --script/--headless): export INDEMMA_RELAUNCH_CODE=75; run; on 75 relaunch once with
INDEMMA_RESTARTED=1 (keeps terminal, Ctrl+C and consumed args).
Risks: restart loop (three guards + read-back: worst one extra start); crash loop if Mobile crashes at boot (way out:
--rendering-method forward_plus or delete renderer.cfg; run.sh may delete it if the restarted process dies within
10 s); hybrid GPUs follow the device Godot really presents on; exports' restart drops --gpu-index; tools sharing the
game's user:// inherit Mobile on an iGPU box (captures to compare should pin --rendering-method); tests unaffected
(own XDG_DATA_HOME). Mobile look unverified: colours, glow, the per-mesh light limit (town lamps) need captures.
Tests: tests/renderer_choice_smoke.gd (table over wanted/needs_restart, write round trip); headless override applied
(renderer.cfg = mobile in a temp XDG_DATA_HOME → get_current_rendering_method() == "mobile"); off screen via
tools/headless_gpu_run.sh (cage) with --gpu-index for NVIDIA (no restart) and the iGPU (one restart, Mobile); CLI pin
(no restart); unwritable cfg (no restart); Mobile vs Forward+ captures.

The renderer menu (and the frame rate cap's) is built in `MainMenu` since 02a5f1fe; `StartupMonitor` no longer names `RendererChoice`.

## As built (2026-09-30)

As designed, with these choices:
- **The restart says what it is** (2026-10-01; the user took the first start of a release build, which closed and
  came back by itself, for a crash). Before it quits the game prints `restart_notice()` on the command line ("Indemma:
  switching to the Mobile renderer for this GPU (...) and restarting once. This is not a crash."), shows the same in
  the notice line and in the middle of the screen (`show_notice()`), and waits `NOTICE_SECONDS` (1.5 s) before
  `restart()`. The second start prints `started_again_notice()`, and run.sh says the same between the two.
- `src/runtime/render/renderer_choice.gd` holds everything: `wanted()`, `needs_restart()` (with a fifth guard, `pinned`),
  `write()` (read back), `decide()`, `restart()`, `choose()` for the menu, `build_menu()` and `check_at_start(host,
  settings)`. `map_explorer.gd` only calls it: one call after the settings load (true = restarting, no load), the
  `renderer` key in `saved_settings()`, one menu line (the coordinator asked to keep logic out of that file).
- **A pin equal to the file.** `running == configured` does not catch `--rendering-method forward_plus` when the file
  also says Forward+ and Mobile is wanted. `pinned()` looks for `--rendering-method` in `/proc/self/cmdline` (main.cpp
  consumes it from `OS.get_cmdline_args()`) and run.sh exports `INDEMMA_RENDERER_PINNED=1`: a pinned start never
  restarts.
- **The engine's own restart** (an export, a bare binary) takes its arguments from `/proc/self/cmdline` where there is
  one, so `--path`, `--gpu-index` and `--display-driver` survive; elsewhere the design's `get_cmdline_args()` + `--path`.
- **Crash guard.** Before it quits to restart, the game writes the renderer stage of the start record (`StartLadder`,
  "The start ladder" below) with the renderer it goes to and the one it came from. A restarted start that dies while that
  renderer comes up leaves the stage open; the next start goes back to the renderer that worked and holds it
  (`[indemma] safe_renderer`), so there is no crash on every start. Under run.sh, a restarted start that dies of a signal
  within 10 s also loses the renderer line of `renderer.cfg` (the other rows stay), so the next start comes up on the
  project's own Forward+ and can read the record at all.
- Game > Renderer is a labelled separator ("Renderer (applies on restart)") and four check entries in the Game menu,
  closed by a separator. Auto from the menu writes what this adapter wants, or removes the file under Compatibility,
  where the adapter is unknown.
- The StartupMonitor's `renderer` row is the last of `STAGES` (so the tests' step indices hold), done from
  `start_run()`, showing the method with the adapter and reason under it, and logged just before the `settled` line.

Verified: `tests/renderer_choice_smoke.gd`; headless with `renderer.cfg` = mobile in a temporary XDG_DATA_HOME, the
engine runs `mobile`; off screen (xvfb, NVIDIA RTX 3060 Ti, no cage and no Radeon Vulkan driver on this machine): Auto,
no restart; fixed Mobile, one restart through run.sh into Forward Mobile, then none; Auto with the file at Mobile,
one restart back to Forward+; pinned, none; unwritable file, none; the bare binary restarts itself with its consumed
arguments; a restarted start that crashed left `renderer.cfg.failed` (the crash guard of that time; since FEAT.565 the
start record holds it, not run on a screen). Mobile against Forward+ off screen (10 views,
NVIDIA): mean luminance within 0.5 %, differences only on edges. Not verified: an integrated GPU choosing Mobile by
itself (the Radeon has no Vulkan driver installed here), the Windows/macOS restart, the per-mesh light limit under
load (Bree at night showed no dropped lamp in these views).

## The frame rate cap (2026-09-30)

Why: an Intel iGPU laptop ran the main thread at 45-83 % of a core while walking, about 11 ms of main-thread work a
frame at any zoom, with frames drawn as fast as the GPU allowed. The user: "fps cap should be configurable, at least
via some settings file"; the default they decided: 30 fps on an integrated GPU, none on a discrete one.

The cap is the engine's own setting, in the same override file as the renderer, so the engine applies it from the
first frame without any script:

```ini
[application]

run/max_fps=30

[indemma]

auto_max_fps=30

[rendering]

renderer/rendering_method="mobile"
```

That is `user://renderer.cfg`, on Linux `~/.local/share/godot/app_userdata/MUME · Room Playground/renderer.cfg`.
`run/max_fps` is the most frames a second, 0 for none; `[indemma] auto_max_fps` is there only where the start chose the
cap itself (below); `[rendering]` only where a renderer was written.

- **By hand:** set `run/max_fps` under `[application]` (0 for none) and delete the `[indemma]` line, or leave it: a value
  that differs from `auto_max_fps` counts as chosen and is left alone.
- **Game > Frame rate cap:** Off / 30 / 60 / 120. Applies at once (`Engine.max_fps`) and writes the file (the
  `[indemma]` mark removed).
- **Default** (`RendererChoice.settle_fps()`, from `check_at_start()`): where the file names no cap, the start writes
  the adapter's (`default_fps()`: 30 on an integrated GPU or a CPU device, 0 on a discrete, virtual or unknown one --
  under Compatibility the adapter is unknown) with the `[indemma] auto_max_fps` mark, and sets `Engine.max_fps` at
  once, so the first start is capped from its first frames and every later one from its first frame. A marked cap is
  decided again at every start (other hardware, same user://); a chosen or hand-written one never is.
- The renderer's own writes (`write()`, `forget()`) keep the cap, and the cap's keep the renderer. run.sh's crash guard
  takes out the renderer line only: the cap stays.
- `--max-fps N` on the command line wins over the file, as the engine has it; the start then leaves `Engine.max_fps`
  alone (`pinned_fps()`). run.sh starts everything but the game (scripts, headless runs, the editor) with `--max-fps 0`,
  since the tools share the game's user:// and would otherwise run capped; `tools/perf_probe.gd --fps=N` sets its own.
- Headless, without persist_settings and on the web nothing is decided or written; tests have their own user://.
- The StartupMonitor's renderer row names the cap.

Verified: `tests/renderer_choice_smoke.gd` (defaults, file round trips with the renderer, the mark, a hand edit kept);
`--expect-fps=30` with the engine run directly over a temporary XDG_DATA_HOME whose renderer.cfg says 30:
`Engine.max_fps` is 30 from the start; off screen under xvfb (NVIDIA): see CHANGELOG. Not verified: the cap on the
Intel iGPU laptop itself, and how 30 fps feels there.

## Render resolution (2026-10-11)

The default is 100 % on every adapter, including integrated GPUs. Existing automatic 75 % settings move to 100 %
on the next start; explicit choices are preserved. 75 % remains available in Game > Graphics… and via
`--render-scale=0.75` as a performance option. The Balanced preset continues to offer 75 %.

## Model texture detail (2026-10-11)

Game > Graphics… > Model textures offers High (up to 1024 px, default) and Low (up to 256 px).
The setting is stored as `[indemma] model_textures="high"` or `"low"` in renderer.cfg and applies
on restart. The previous `character_textures` key is read as a fallback. Render scale is independent.
The profile preview always uses High, a viewport four times its display dimensions, and MSAA 4x.

All 832 installed Meshy models have both variants, including players, NPCs, creatures, weapons,
props and fitted wall kits. `data/meshy_texture_variants.json` maps canonical catalogue paths to
Low resources. The body loader, world loaders, material pinning and background kit warmer resolve
that mapping before reading resources; missing variants fall back to High. Other packs are unchanged.
Player Low resources remain under `players/low`; other Low resources are under
`assets/texture_variants/meshy/low`, retaining the original relative directory structure.

`tools/meshy/texture_variants.py` indexes original downloads and matches their atlas pixels to
finished textures. Matches must pass both thumbnail and full pixel comparisons, including alpha.
It replaces only embedded image buffer views; geometry, UVs, normals, skins, animations and material
parameters remain unchanged. Existing 1024 px textures are kept, as are reduced edited atlases with
no matching original. High is a size ceiling, not a promise to recover missing detail or upscale pixels.
Both embedded images and Godot's extracted sidecars are written together to avoid stale imports.

```bash
python3 tools/meshy/texture_variants.py --models data/meshy_texture_variants.json \
    --source-root ~/mume/storage/meshy \
    --source-root ~/mume/storage/meshy-community --plan plan.json
# Review source matches before building; retain the backup for repeatable runs.
python3 tools/meshy/texture_variants.py --plan plan.json --build --backup before
./run.sh --headless --import
```

The model inventory accepts either a JSON array of canonical GLB paths or the variant manifest. The batch inventory, match
plan and backups for this run live outside git in `storage/model-quality-audit/all-meshy/`.
The earlier 49 player models were rebuilt from their original rigs with smooth normals using
`tools/blender/player_texture_variants.py`; its special fists model retains its hand-bending recipe.
The general texture pass preserves that work and the individual finishing recipes used by other packs.

## The first start's pick: one rough hardware table (FEAT.573, ADR 0298; the adapter rule of FEAT.556 grown)

The renderer and the graphics preset a machine's first start comes up on are picked by one function,
`StartPick.pick()` (src/runtime/render/start_pick.gd), from one table, `data/render/adapter_rules.json`. The sketch at
the top of this page (Mobile on an integrated GPU, Forward+ on a discrete one, decided in `RendererChoice.wanted()` by
the adapter's type) and FEAT.556's `AdapterRule` are both folded into it; neither decides anything any more.

- **What is asked of the machine**: the adapter's name, its kind (`integrated`, `discrete`, `virtual`, `cpu`; empty where
  it cannot be seen, which is always so in the launcher: it runs on Compatibility), the memory in MB (0 where unknown) and
  the OS name. Not asked: graphics memory (the engine does not report an adapter's total) and anything about shaders
  (FEAT.573, "Question for the user").
- **A row** has an `id`, a `tier`, a `preset`, a `renderer`, its reason in words (`why`) and one or more conditions, all
  of which must hold: `adapter` (pieces of the name, any one found in it, case ignored), `adapter_not` (none found), `os`,
  `kind`, `ram_below_mb` (memory known and below), `ram_from_mb` (memory known and at least). "GPU generation" is the
  adapter names: a few per vendor, plain text, no patterns. A row may also name `warm_up` (`auto`, `on` or `off`),
  written after the preset: the Minimum preset leaves the warm-up to the machine (PERF.132), so the rows for a card
  that fails in the warm-up and for drawing by the processor say `"warm_up": "off"` themselves.
- **Tiers, most cautious first**: `fragile` (a card known to fail: the bar Mac's Radeon Pro 5300M on macOS, Minimum on
  Mobile, ADR 0292), then `careful` (a software renderer, little memory, an integrated chip by kind or by name, an older
  card), then `strong` (a recent upper-range card with 16 GB of memory or more: the top preset on Forward+). A row of an
  earlier tier wins over any row of a later one, wherever the rows stand in the file; inside a tier the first row wins.
- **A machine no row matches** gets the table's `otherwise` row: Forward+ and Balanced, the middle preset (the main
  features on, not everything at its maximum).
- **Who picks.** The launcher, before the first start, on a scratch copy of the file, and writes it at Play
  (`LauncherGraphics`). The game itself only where it was started without the launcher (`StartPick.settle()`, from
  `RendererChoice.check_at_start()`), through the same function.
- **Written once, then marked**: `[indemma] adapter_rule = "<row id>"`. A marked file is never picked for again, on any
  machine; under Auto a later start holds the renderer the file names, whoever wrote it (the pick, or the player in the
  launcher's panel).
- **Never over a player's choice**: nothing is written when Game > Renderer holds a fixed renderer, when the file names a
  renderer other than the pick's, when it holds a row of the presets or a frame cap or render scale the game did not
  write itself, or when a clean start is on record for this adapter (`StartLadder.clean_on()`): the pick is the first
  start's, an installed game that has been running keeps what it has.
- **Auto without a pick** (a machine that had started before, or a player's own rows): the renderer Auto wants is the
  table's for this machine (`StartPick.automatic()`), and nothing where the start cannot see the adapter's kind
  (Compatibility).
- To turn it off (a tester): put `adapter_rule = "off"` under `[indemma]` in `user://renderer.cfg`.
- Rule test: tests/start_pick_smoke.gd.

## The start ladder: a start after a death comes up safer (FEAT.565, FEAT.556, FIX.996, FIX.1002)

Nothing can be caught at the moment a GPU hangs or a driver ends the program, so every risky stage of a start is written
to one record before it runs and taken out when it is through: `user://start_record.json`, owned by `StartLadder`
(src/runtime/render/start_ladder.gd; facts `start.stage_record` and `start.land_bake_allowed`). The next start reads it in
`RendererChoice.check_at_start()`, after the first start's pick. The decision is one pure function,
`StartLadder.decide(record, seen, mode)`; the writers only call `enter()`, `leave()`, `move()`, `clean()` and `closed()`.

| Stage | Entered by | Left when |
| --- | --- | --- |
| `renderer` (the renderer coming up) | the process before: the launcher at Play (`launch()`), or the game before it restarts for its renderer | the game's start reads it as its own (the restart's mark, or the launcher's id in `INDEMMA_START_ID`) |
| `world_frame` (the load up to the first world frame) | the first map load's beginning (`check_at_start()` only marks the record as this start's, `watch()`: a game left before it loads a map is no death) | the start-up monitor finished loading |
| `warm_pass` (the shader warm-up's pass) | `ShaderWarmup.begin()`, with whether the heavy kinds are in the hold and the device | 120 frames after its view is shown (`warm_through()`, which also proves the device for the heavy kinds) |
| `land_variants` (the land's shader variants compiling) | `LandBake.setup()` | the variants compiled |
| `land_draw` (the land bake's first fill) | the first tile's first pass | the first fill is all baked, or the bake stopped at its ceiling |
| `first_minute` | loading finished | the start is stable: 30 s on with the land bake idle, at the latest 180 s on (`stable()`); then the start is clean and its adapter goes on the record's clean list |

The stage that stopped is the last one entered and not left. A risky stage entered after the clean mark (Land detail
raised an hour in) opens the record again until it is through. A game that ends by itself closes its record
(`closed()`), so only a death leaves a stage open.

What "safer" means is a ladder per stage (`StartLadder.LADDERS`); the rung taken is the first that changes the settings
the dead start ran on (the record keeps them: renderer, whether on Minimum, the warm-up's hold, Land detail), so two
starts never die in the same stage on the same settings:

| Stage that stopped | Rungs, in order |
| --- | --- |
| `renderer` | back to the renderer a restart came from; else Mobile (from Forward+); Compatibility |
| `warm_pass` | the warm-up without its heavy kinds in the hold (the device is no longer proven); the warm-up off; Minimum; Mobile; Compatibility |
| `land_variants`, `land_draw` | Land detail off; Minimum; Mobile; Compatibility |
| `world_frame`, `first_minute` | Minimum on the same renderer, with the warm-up off unless a flag forced it; Mobile (from Forward+); Compatibility (FEAT.556's order) |

- One rung per death, never back up by itself. A start on Compatibility with nothing left says so and changes nothing.
- Rows are written only after a death, and only the rung's own (the warm-up row, Land detail, the Minimum preset, the
  renderer with its mark `[indemma] safe_renderer`); while the file still names the marked renderer later starts hold
  it; a row or renderer the player sets afterwards stays.
- The start says why in one sentence naming the stage ("the last start stopped while the land was drawn into its
  textures, so this one uses Land detail off; Game > Graphics can change it back."): in the log, as a flash, in the
  start panel's renderer row, and in the launcher's Graphics panel.
- A death on another adapter (the card was changed) takes no rung here.
- To turn it off: `safe_start = "off"` under `[indemma]` in `user://renderer.cfg` (default `auto`).
- **The land bake's trips** (FIX.1002) are a field of the same record: a bake stopped at its ceiling
  (`BUDGET_CEILING_MS`, `BUDGET_HARD_MS`) counts once a start, a clean fill resets the count, and after two the bake is
  not made (`StartLadder.land_verdict()`; the land draws live, one log line says so) until Graphics > Land detail, the
  adapter or the renderer changes.
- For a test on a real start: `--start-dies-in=STAGE` after `--` ends the process as it enters that stage.
- Rule test: tests/start_ladder_smoke.gd (every stage, every setting).

## The launcher's Graphics panel (FEAT.556, FIX.996)

The launcher (Compatibility, so it starts where the game does not) offers the start settings before Play: the preset
(Auto, Minimum, Laptop, Balanced, Full) and, each changeable on its own, the renderer, the shader warm-up, land detail,
render scale, frame cap and the three texture rows. `LauncherGraphics` (src/runtime/launcher/launcher_graphics.gd) holds it.

- **Pre-selected.** The same owners the game runs at its start are run on a scratch copy of the file, so the panel shows
  what the game would write and the game's file is not touched until Play: first start, `StartPick.settle` (the pick of
  the table, "The first start's pick" above; the launcher cannot see the adapter's kind, so there the rows that read the
  name decide); after a start that died (a stage left open in the start record), `StartLadder.settle`, with its
  one sentence naming the stage; after a clean start, the file as the player left it. A clean start is one the record's
  clean list holds for this adapter (the Vulkan and the OpenGL name of one card are one adapter; `StartLadder.clean_on`).
- **One line says what was picked and why**: "Picked for this computer: Balanced on Forward+: a graphics card the table
  does not know: Forward+ with the main features on (row unknown). You can change this later under Game > Graphics."
  The line names the pick only while the panel still shows it.
- **Open once.** The panel opens by itself after a start that died, and once on the first start with an adapter
  (`seen_adapter` in launcher-settings.cfg), saying "You can change this later under Game > Graphics."
- **Play writes** through `RendererChoice` and `GraphicsSettings` only (`store_preset` for the preset's other rows, then the
  panel's rows) and carries the pick's mark and the ladder's renderer mark; then it closes the death it showed and
  writes the renderer stage of the start it makes (`StartLadder.launch()`), so the game's start takes no rung again over
  what the player chose, and a game that dies before any of its script runs is found by the next launcher. Auto removes
  every start row and both marks: the game decides again.
- **The export.** `RendererChoice` names `StartPick`, `StartLadder` and `RenderScale`, so the Launcher preset lists them,
  `SystemReport`, `ErrorRing` and `data/render/adapter_rules.json` (tests/test_launcher_export.py). The record's readers
  live in `StartLadder` and `RenderScale.gpu_source` is given by the game, so the
  launcher carries no `ShaderWarmup`, `FrameBudget` or material code.
