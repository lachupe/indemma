---
id: "FEAT.480"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "4c9c4cf54218 2026-12-03"
stage: "shots"
branch: "feat/fight-line-prompt-480"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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
Implemented: target_bar.gd: own HP (OwnHealth, CharVitals) before the target; "→ you" in danger; danger edge in a fight; FOLD_ORDER fold rule (Pose, Fight, State) on a HUD
Validation: tests/fight_prompt_smoke.gd (Gandalf tanking, you tanking, out of a fight, 1280 fit: 628 px fits unfolded); badges_smoke "→ you" colour
Next action: land with feat/ux-package; picture check of the line in a fight
Blockers / unverified: none

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: the fight line (your HP, target and condition bar, tank and condition bar) is not shown
Missing view: not a room picture: HUD capture of the fight line during a fight with another avatar tanking: own HP bar '66/66', target with six-step bar and word, tank with bar and word, in danger colours
