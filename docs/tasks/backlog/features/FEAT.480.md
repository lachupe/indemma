---
id: "FEAT.480"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.480 — Fight line reads like MUME's prompt: your HP, the target and its condition, the tank and its condition

## Goal and scope

The user, 2026-12-03 (exact words): "Just to make sure, the action bar - fight bar, does it already show HPs of the one who is
tanking for you and who it is? The classic mume prompt your hp, target and his hp, tanking guy and his hp. This would be great
at does not come as easy visually". Then: "Yes, please and assign an agent to implement."
Today the fight line (src/runtime/hud/target_bar.gd) shows the target with its condition bar (Char.Vitals `opponent-hits`)
and the buffer, "→ Gandalf wounded" (`buffer`, `buffer-hits`); the player's own HP is only in the player's frame at the top
left. In a fight the line reads like the prompt, one line, left to right: your HP (a small bar and "66/66"), the target
and its condition bar, the tank and their condition bar. MUME gives the opponent's and the tank's health as words only;
show the word as the six-step bar and the word, never invented numbers. Fight colours from the palette (danger), matching
the avatar's red "fighting" state (FEAT.477) and the room info's fight highlight.

## Acceptance

- In a fight the line shows your HP, target, its condition, tank, its condition, in that order, from the one owner of
  each (CharVitals, TargetState); out of a fight it is as before.
- "→ you" when you tank, in the danger colour.

## Validation

A smoke feeding Char.Vitals in a fight: the order and the words; one with you tanking; one out of a fight.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: a worker on feat/ux-package's base (target_bar.gd)
Blockers / unverified: none
