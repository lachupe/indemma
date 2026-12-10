---
id: "FIX.1048"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1048 — A player's own '#bind Middle on mob' no longer works on a people row (examine_popup_smoke red on main since FEAT.575's config tree)
## Goal and scope

examine_popup_smoke fails on main (36a48d3383, 2026-12-10): after `#bind Middle on mob=#examine $mob`, a middle press
on the orc's row (InfoBar.row_pressed -> InputController.row_pressed -> CommandRunner.figure_press) opens no examine
popup. It passed on 2026-12-09 before FEAT.575 (config tree: system < core < character by includes, one resolver)
rewrote input_profile.gd, input_bindings.gd and command_runner.gd. Likely the resolver's table (InputBindings._bound,
read by mouse_binding()) is not rebuilt when #bind writes a layer (CommandEngine._bind -> changed), so the new binding
is not seen at once. FIX.239 rule: every button on a figure's row runs the figure's mouse Binding.

Fact and owner: input bindings -> the FEAT.575 resolver (InputBindings).

## Acceptance

- A #bind of a mouse input on mob/player answers on the next press, in the world and on a row; examine_popup_smoke green.

## Validation

examine_popup_smoke; input binding smokes; quick_gate.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing; for FEAT.575's owner.
Validation: red on main: <storage>/tmp/hunt/sf2/examine_popup_smoke.log
Next action: FEAT.575's owner checks the resolver's rebuild on #bind.
Blockers / unverified: the cause above is read, not run.
