---
id: "FEAT.573"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.573 — The launcher picks the first start's preset from a rough hardware table (GPU generation, RAM), Forward+ and a middle preset otherwise
## Goal and scope

The user, 2026-12-09 (ADR 0298): "I'd propose forward+, may be a sort of calibration though? Query gpu generation, shaders amount, ram amount and have a very rough table saying - noice, go ultra? This should be launchers job to do. Otherwise as default, it's set to forward+, but in something like usual arch settings. Not everything max, but main nice features enabled."

Before the first start the launcher reads what it can ask the machine (the adapter's name and kind, its graphics memory where
the driver says it, the RAM) and looks it up in a rough table kept as data: a row gives a renderer and a preset, the best
rows the top preset. A machine no row matches gets Forward+ and a middle preset (the main features on, not everything at its
maximum). The fragile list of FEAT.556 (`data/render/adapter_rules.json`) wins over the table; the player's own choice wins
over both. The launcher's Graphics panel (FEAT.556) shows what was picked and why in one line.

Today: `RendererChoice` (`src/runtime/render/renderer_choice.gd`) decides per adapter (Mobile on an integrated GPU, Forward+ on
a discrete one) and `AdapterRule` writes Minimum + Mobile for the one listed Mac. One owner must come out of this: the table
is the adapter rules' file grown, not a second file beside it.

Fact and owner: the first start's renderer and preset; today `src/runtime/render/adapter_rule.gd` and `renderer_choice.gd`
(`tools/facts.py who adapter`); the row is rewritten in the same branch.

## Acceptance

- A rule test over the table: every row names a real renderer and preset; a fragile row always wins; an unknown machine gets Forward+ and the middle preset.
- The pick happens in the launcher before the game's first start and is never applied over a player's choice.
- The panel names the pick and the row that made it.

## Validation

Rule tests on the table and the pick (stubbed adapters: the bar Mac, an Intel integrated GPU, a recent discrete card, an unknown one); the launcher's tests; quick gate.

## Decisions and evidence

- ADR 0298, decision 1.
- Open with the user: what "shaders amount" means for the table (read as: how much the machine has to compile, or its shader limits).
- Which preset is the "middle" one: Balanced as it stands, unless the user's own test-machine settings differ from it (compare first).

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: compare the user's own settings on the test machine with Balanced, then the table's first rows
Blockers / unverified: none
