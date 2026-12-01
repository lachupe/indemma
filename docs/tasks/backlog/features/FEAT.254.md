---
id: "FEAT.254"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.254 — Repair gestures: a tool dropped on an item asks Mend; wearing a misfit offers Resize in the armourer's room
## Goal and scope

Split from FEAT.188 (2026-11-11, the shop window package) on the design adviser's advice: the two gestures need MUME
wording nobody has seen yet, while the verbs themselves landed with FEAT.188 (Mend and Resize in the inventory's menus
and the shop's Mend tab, through MMapper's shop.mend and shop.resize, one rule: `ShopWindow.repair_verbs()`).

- Dragging a repair tool (a hammer; MUME's help mend.txt: "Some people may be able to mend equipment themselves, if
  they have the necessary tools") onto a carried item asks the same Mend, in a mending shop. Needs: which items are
  tools (a classifier kind or an MMapper item flag), and whether self-mending is a different command.
- Wearing a piece that does not fit (MUME's line for it, to be read live and parsed in MMapper into a typed flag)
  offers Resize for it while the character stands in an armourer's room.

Files: src/runtime/hud/inventory_window.gd (drop target), src/runtime/hud/inventory.gd, MMapper's wear reader.

## Acceptance

- A tool dropped on a carried item in a mending shop asks shop.mend for that item, and only where repair_verbs() offers Mend.
- MMapper reports a worn misfit as a typed flag (never client wording); with it, Resize is offered for that item in an armourer's room.

## Validation

A rule test for each gesture; MMapper test for the misfit flag with the live line; a live pass at the King's Armoury
(costs money: ask the user first).

## Decisions and evidence

- MUME's misfit lines, from the user's logs (keep/info/logs, 2026-11-11 grep): on wearing, "A fine chain mail shirt
  seems to be too small for you." (also "It is too large for you.", "It doesn't fit you at all.", "They are too small
  for you."; a fitting piece "They fit you well."). The resize itself: "Angdil resizes a white chain mail coif to fit
  you." then "Angdil tells you 'The total comes to 11 gold 3 silver 84 copper.'".
- FEAT.188's acceptance kept the verbs; these two gestures moved here (adviser, 2026-11-11: the misfit line is unseen;
  the hammer drop is low value since the user rarely hand-drags).

## Handoff / resume

Updated: 2026-11-11 (ThinkPad shop-window session)
Commit: none
Implemented: nothing
Validation: none
Next action: MMapper reads the misfit lines above into a typed flag on the worn item; then the client's Resize offer
Blockers / unverified: the tool items (which are hammers, and whether self-mending is its own command)
