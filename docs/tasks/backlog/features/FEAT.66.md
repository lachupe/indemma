---
id: "FEAT.66"
kind: "feature"
status: "open"
priority: "P2"
area: "assets/items"
legacy_id: "FEAT.32 (dressing branch, 2026-10-14; renumbered 66 on landing)"
owner: "unassigned"
source: "User request in conversation, 2026-10-14"
---

# FEAT.66 — Colour from item names: dyed, painted and coloured gear tinted at draw time
## Goal and scope

The user, 2026-10-14: "We have painted (dyed) armour, like green fine metal breastplate and lots of
plain equipment may also have colour." Split out of FEAT.62 so it can come before full dressing: it
applies to what is drawn already (the wielded weapon, shields, accessories) and to worn gear once
FEAT.62 lands.

- Read colour and material words from the MUME item name: dyes and paints ("green", "crimson",
  "painted"), plain colours ("black cloak"), materials ("silvery", "golden", "bone", "leather").
- A table maps each word to a muted tone in the Tolkien palette; `docs/weapons.md` "Design" already
  tints weapon primitives (black/dark to dark iron, silvery/steel to steel, golden to gilt, bone to bone):
  extend that one table, do not start a second.
- A dyed or painted piece tints its paintable surface only (a mask in the model or texture), the metal
  edges and fittings stay metal; plain cloth or leather takes the colour whole.
- One shared shader/material path for the tint, the colour-space helpers per AGENTS.

## Acceptance

- "a green fine metal breastplate" shows muted green paint over metal; "a black cloak" a near-black
  cloak; a name without a colour word keeps its category's default.
- One model per category; colours by tint at draw time, no model per colour.
- Forward+, Mobile and Compatibility look the same.

## Validation

A table test (names to tones, from real names counted in the logs, as `docs/weapons.md` counted
weapons); a shader smoke; the quick gate.

## Decisions and evidence

- First count which colour and dye words MUME uses (powwow logs, `data/items/`, `data/mobs/mobs.json`
  MumeDB gear) before fixing the table.
- Models made for tinting want clean UVs and a paint mask: Tripo's Smart UV (FEAT.63) or masks painted in
  Blender.

## Handoff / resume

Updated: 2026-10-14
Commit: branch `claude/feat-dressing-task` (this record only)
Implemented: nothing
Validation: none
Next action: count the colour words in the logs and item data
Blockers / unverified: none
Proposed TODO / changelog text: none until built
