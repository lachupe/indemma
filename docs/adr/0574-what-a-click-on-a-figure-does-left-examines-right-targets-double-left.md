# 0574 — A left click examines and selects, a right click targets, a double click labels, and no click attacks
Status: accepted
Date: 2026-12-28   Decided by: the user
Tags: input, hud, settings   Tickets: FEAT.797, FEAT.366, FEAT.58, MAPEDIT.1442

## Evidence
The user on 27 December: "Misclicking may be VERY bad. So I do not want to hit by clicking automatically", with the case of a friend standing where an orc stood a moment before. The user on 28 December: "Left click examines, opens the menu, sort of selects for the "positive" actions. Right click sets the target." and "Let double click label with a new label. Something creative, easy to notice, random."

## Context
Left click selected and opened a small card, double click set the target and right click examined (FEAT.366, FEAT.58). Figures move during a fight, so a click can land on somebody else than the one aimed at.

## Decision
- On a figure in the world, or on its row of the room card, for creatures and players alike:
  - left click examines it, opens the details dialog with its actions and makes it the selection (dashed blue ring); the target stays;
  - right click, let go without a drag, makes it the target (solid red ring) and sends nothing;
  - double left click labels it with a random word of `data/combat/label_words.json`.
- No click attacks. Attacking is a key or a button.
- The two rings differ in shape as well as colour. One figure can carry both.
- The fight line has "Label ff", which labels the target `ff`.
- Clicks on items, doors and rooms stay as they were.
- All of these are bindings in `data/config/system/keys.txt`; the player can change them.

## Why
A wrong click then costs an examine, a target to correct or a label, never a blow at a friend.

## Consequences
- Replaces, for figures, the left and double click of FEAT.366, the right click of FEAT.58 and the small card kept by MAPEDIT.1442. `#card WORD` still shows that card.
- Amended 2026-12-30 (MAPEDIT.1786): with mouse look on, in first and third person, a right click targets what the mark in the middle points at, as in the high view. The user: "it should work exactly as high view clicking". Before, the right button did not target there.
- Amended 2026-12-30 (MAPEDIT.1786): a right click on bare room in the world does nothing; the room menu opens from the minimap or with `#roommenu` (formerly `#menu`). The user: "I would just hide this menu for now, btw. Not needed", "room click menu stays in minimap".
- Open: whether figures should keep their places during a fight.

## Sources
FEAT.797 (notes of 2026-12-27 and 2026-12-28), `docs/current/hud-and-input.md`.
