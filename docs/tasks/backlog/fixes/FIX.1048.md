---
id: "FIX.1048"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "43c31b45dd75 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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

## Decisions and evidence

Cause (read in code, 2026-12-10): a layer edit (#bind, #unbind, #include, #import, the reset) changed the engine's layer in
memory, queued its file (ConfigTree.save -> IoQueue.replace) and then MainMenu.load_key_layers() read every layer
again from disk before laying the resolver. The edit lived only if the write had landed first: never in a script run
(ConfigTree refuses to write, FIX.697), and racing the queue in the game. Fix: an edit lays the resolver from the layers
in memory (MainMenu.lay_keys()); #include re-stacks first; load_key_layers() is left for real loads (a profile chosen,
#rules reload).

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/bind-relay
Implemented: CommandRunner.on_changed, import and reset_bindings lay from memory through MainMenu.lay_keys().
Validation: pending (Godot waits for pkg17b)
Next action: examine_popup_smoke and the bindings smokes, gate, hand over.
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (43c31b45dd 2026-12-10 A rules edit lays the key resolver from the layers in memory, not from); not re-verified by picture.
