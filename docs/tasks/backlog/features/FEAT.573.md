---
id: "FEAT.573"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "210c3cb055c6 2026-12-10"
closed: "2026-12-16"
---

# FEAT.573 — The launcher picks the first start's preset from a rough hardware table (GPU generation, RAM), Forward+ and a middle preset otherwise
## Goal and scope

The user, 2026-12-09 (ADR 0298): "I'd propose forward+, may be a sort of calibration though? Query gpu generation, shaders amount, ram amount and have a very rough table saying - noice, go ultra? This should be launchers job to do. Otherwise as default, it's set to forward+, but in something like usual arch settings. Not everything max, but main nice features enabled."

Before the first start the launcher reads what it can ask the machine (the adapter's name and kind, its graphics memory where
the driver says it, the RAM) and looks it up in a rough table kept as data: a row gives a renderer and a preset, the best
rows the top preset. A machine no row matches gets Forward+ and a middle preset (the main features on, not everything at its
maximum). The fragile list of FEAT.556 (`data/render/adapter_rules.json`) wins over the table; the player's own choice wins
over both. The launcher's Graphics panel (FEAT.556) shows what was picked and why in one line.

Before this ticket `RendererChoice` decided per adapter type (Mobile on an integrated GPU, Forward+ on a discrete one) and
FEAT.556's `AdapterRule` wrote Minimum + Mobile for the one listed Mac. One owner came out of it: the table is the adapter
rules' file grown, not a second file beside it.

Fact and owner: the first start's renderer and preset, `src/runtime/render/start_pick.gd:pick` (fact row `start.pick`,
`tools/facts.py who start_pick`).

## Acceptance

- A rule test over the table: every row names a real renderer and preset; a fragile row always wins; an unknown machine gets Forward+ and the middle preset.
- The pick happens in the launcher before the game's first start and is never applied over a player's choice.
- The panel names the pick and the row that made it.

## Validation

Rule tests on the table and the pick (stubbed adapters: the bar Mac, an Intel integrated GPU, a recent discrete card, an unknown one); the launcher's tests; quick gate.

## Decisions and evidence

- ADR 0298, decision 1.
- Design, decided by Fable, 2026-12-09 (the user away; each fills in ADR 0298, none changes it):
  1. **One owner.** `StartPick.pick()` (`src/runtime/render/start_pick.gd`) over `data/render/adapter_rules.json` (the
     adapter rules' file grown, version 2) decides the renderer and the preset. `AdapterRule` is gone and
     `RendererChoice.wanted()` no longer reads the adapter's type: both call the one function. Fact row `start.pick`;
     a check forbids the name `AdapterRule` from coming back.
  2. **What is asked of the machine**: the adapter's name, its kind (integrated, discrete, virtual, cpu), the memory, the
     OS. The launcher runs on Compatibility and cannot see the kind, so every kind row has a twin that reads the name.
     The vendor is not asked (the name carries it; the vendor string differs between Vulkan and OpenGL drivers).
     Graphics memory is not asked: the engine reports what is used, not what the adapter has.
  3. **Tiers.** `fragile`, then `careful`, then `strong`; an earlier tier wins wherever its row stands in the file, and
     inside a tier the first row. No cautious row may name the top preset; every strong row names it (rule test).
     A row's `adapter` is a list of plain pieces of the name (any one found, case ignored), `adapter_not` a list none
     of which may be found; no regular expressions (the architecture rule on patterns in `src/`, kept at its count).
  4. **The rows** (rough, erring to the middle): fragile: the Radeon Pro 5300M on macOS, Minimum on Mobile (FEAT.556's
     row, its id kept). Careful: a software renderer or a processor device, Minimum on Mobile; less than 6 GB of
     memory, Laptop on Mobile; an Apple M chip, Balanced on Mobile; an integrated chip by kind, an Intel chip that is
     not an Arc, an AMD "Radeon Graphics"/Vega chip, an older card (GeForce GT/MX and three-digit GTX, Radeon HD and
     R5/R7/R9), each Laptop on Mobile. Strong: NVIDIA RTX xx60 to xx90 of the 20 to 50 series, AMD RX 6700 and up, 7700
     and up, 9060 and 9070, each only with 16 GB of memory or more: Full on Forward+. Anything else: Forward+ and
     Balanced. None of the cautious rows but the Mac's is measured; they follow the old rule (Mobile on an integrated
     GPU, measured 2026-09-30) and the Laptop preset's purpose.
  5. **The middle preset is Balanced.** Compared with the user's words ("Not everything max, but main nice features
     enabled") and with the test machine's own file on 2026-12-09 (render scale 100 %, no frame cap, land detail high,
     water high, volumetric clouds, full trees, fine ground, and the lighting rows SDFGI, SSAO and SSIL on, which no
     preset sets). Balanced has the main features on (the sun's shadow, full trees, near tree shadows, fine ground,
     medium land, water reflections low) and the maxima off (render scale 75 %, cap 60, flat clouds, two cascades,
     normal props). The test machine's own file is nearer to Full than to Balanced, and that machine matches a strong
     row and gets Full; Balanced differs from it most visibly in the render scale (75 % against 100 %). The presets'
     rows are `GraphicsSettings`' fact and are not changed here.
  6. **First start only.** The pick is written when the file holds no mark, nothing a player chose, and no clean start
     is on record for the adapter: an installed game that has been running keeps what it has. Written once and marked
     `[indemma] adapter_rule = "<row id>"` (FEAT.556's key and its `off` switch kept). A marked file is never picked for
     again; under Auto a later start holds the renderer the file names. This also closes a hole of FEAT.556's panel: a
     renderer chosen in the launcher on a machine with no rule was taken back by the game's own Auto at the next start.
  7. **The game without the launcher** picks through the same function with the kind known. Under Auto with no pick
     written, the renderer wanted is the table's for the machine, and nothing where the kind cannot be seen
     (Compatibility), as before.
  8. **The panel's line**: "Picked for this computer: PRESET on RENDERER: the row's reason (row ID). You can change this
     later under Game > Graphics.", shown only while the panel still shows the pick.
  9. **Left as they are**: the frame cap's and the render scale's defaults by adapter kind (`RendererChoice.default_fps()`,
     `default_scale()`): other facts, and a written preset sets both anyway. The launcher's Auto choice: it removes the
     rows and the mark, and the game then picks for itself at its start.
- Visible change to expect: a first start on an integrated GPU now gets the Laptop preset (no sun shadow, near props,
  light trees) where it got only Mobile, 30 fps and 70 % scale; a first start on an unlisted discrete card gets Balanced
  (75 % scale, cap 60) where it got the bare defaults (100 %, no cap).

## Answer 2026-12-09

- "Shaders amount": the user, 2026-12-09: "we know hystorically how many shaders each generation hand". Read (by Fable) as: the number of shader units a GPU generation has is known per generation, so the table's rows by generation carry it; nothing more is asked of the machine. A row's strength may be set from that known figure when the table is refined.
- The middle preset for a card the table does not know is Balanced as it stands (render scale 75 %, cap 60): the user, 2026-12-09: "yes".

## Handoff / resume

Updated: 2026-12-09 CET
Commit: branch feat/573-launcher-hardware-table (not landed)
Implemented: the table (`data/render/adapter_rules.json`, version 2), `StartPick` (pick, settle, the machine's facts) in place of `AdapterRule`; `RendererChoice.wanted()` and `decide()` through it; `SafeStart.clean_on()` (the clean-start check, moved from the launcher's panel); the launcher's panel pre-selecting the pick and naming it in one line; the fact row `start.pick`; docs/renderer-choice.md, "The first start's pick"
Validation: see "Run" below
Next action: the coordinator's gate (tools/quick_gate.sh, not run by the worker: the test machine was busy), then a look at the launcher's panel line on the test machine
Blockers / unverified: no run on a Mac, an Intel or an AMD integrated chip or Windows: the name patterns are read from known adapter strings, not seen on those machines

Run (worker, 2026-12-09, on the test machine, each through `tests/run_all.sh --jobs=1 NAME` and its slot; no map loaded):
- passed: start_pick_smoke, launcher_graphics_smoke, launcher_run_smoke, architecture_smoke (no allowance raised), system_report_smoke, renderer_choice_smoke, safe_start_smoke, graphics_settings_smoke
- passed (Python): `python3 -m unittest tests.test_project_audit tests.test_fact_owners tests.test_launcher_export tests.test_task_index tests.test_tiers_declared tests.test_uid_check`; `python3 tools/facts.py check`; `python3 tools/gdlint_check.py check` on the changed scripts (nothing new)

NOT run (the test machine was busy; the coordinator's):
- `tools/quick_gate.sh` (the one gate), then `tools/handover_check.sh`
- the whole fast tier: `tests/run_all.sh --tier=fast`
- any start of the launcher or the game on a screen: the panel's line is checked by its rule test only, not seen

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
