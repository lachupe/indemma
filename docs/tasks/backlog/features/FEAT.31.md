---
id: "FEAT.31"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
legacy_id: "FEAT.31"
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 0b7de8b55 (2026-10-17) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.31 — Oil flasks refill the lantern: inventory actions on the flask and the lantern
## Goal and scope

The user (TODO list, 2026-10-14): "oil flasks should be used to refill lantern, inventory actions are required."

Today half of this exists. A lantern (kind `light/lantern`) gets "Fill with oil", which sends `fill inventory.<n>` or
`fill equipment.<n>`. The oil flask itself offers nothing for filling. It is classed as a potion, so the menu offers
Drink, Sip, Pour into... and Fill from room water, which are wrong for lamp oil. In the user's session the lantern
and "a dark coloured flask" were both `<worn on belt>`, i.e. in equipment
(`captures/live/all-2026-10-14-230826.log` lines 220-222).

- Verbs per item: `src/runtime/hud/inventory_window.gd:869-898` (`add_item_actions()`); light gets Light/Snuff, lantern adds
  `fill` (:887-890), labelled "Fill with oil" (:895), enabled only with `controller.item_actions` (:897). Quick
  actions: `show_actions_menu()` :819-853, dispatch `run_quick_action()` :900-913.
- Sending: `src/runtime/hud/inventory.gd:683-718` (`item_action()`; `fill` allowed at :684, one argument only, :718).
- The existing two-item pattern to copy: Pour into... (`open_destinations("pour")`, `inventory_window.gd:922-960`;
  `commit_destination()` :976-988).
- Classification: `data/items/categories.json:65` (`light/lantern`), `:89` (flask/bottle/vial -> `potion/potion`);
  `data/items/items.json:4974-4988` "dark coloured flask" ("It is full of a black liquid.", belt slot); classifier
  `src/runtime/data/item_classifier.gd`. No oil kind exists.
- MUME syntax: `/home/db/mume/mume-help/fill.txt:1-7` (`fill lantern` fills "your lantern with oil from a dark
  coloured flask or other source"), `faq3.txt:43-45` (refill while wearing it), `pour.txt:58` (fill, not pour). A
  two-argument `fill <lantern> <flask>` is not documented; MUME picks the source itself.
- MMapper tracks `fill` (`/home/db/mume/MMapper/src/parser/ItemLines.cpp:714`) but `ItemActionEnum`
  (`ItemLines.h:84-96`) has no FILL success, so the result stays "unknown".
- Documented: `docs/inventory.md:217`.

Proposed shape (menu entries only, no new keys):
- An `oil` kind for "dark coloured flask" (a categories.json rule ahead of the generic potion rule); oil gets no
  Drink/Sip.
- On the oil flask: "Fill lantern" (sends `fill <lantern selector>`); with several lanterns, "Fill lantern..." as a
  picker like Pour into....
- On the lantern: keep "Fill with oil"; show it from equipment as well as inventory (check it does today).

Question for the user: are these two entries ("Fill lantern" on the flask, "Fill with oil" on the lantern) the
wanted places, or only one of them?

## Acceptance

- With a lantern and an oil flask in inventory or equipment, both items' menus offer the fill; choosing it sends
  one `fill` command MUME accepts and the lantern's state/the flask's contents update after the reply.
- The oil flask is no longer offered Drink/Sip.
- Several flasks or lanterns: the player chooses which, or the choice is limited to what MUME will use.

## Validation

- A mapless smoke on the item menu: a lantern + "dark coloured flask" inventory gives the expected verbs and the sent
  command string. `tools/quick_gate.sh <that smoke>`.
- Live (user): fill a lantern from a flask once; capture MUME's reply so MMapper can read it (needed for a FILL
  success event).

## Decisions and evidence

- Investigation 2026-10-14 (records/user-todo-1014), from code and the user's capture; no Godot run.
- Open: MUME's reply wording to `fill lantern` is not in any saved log; whether `fill equipment.<n>` works with the
  selector prefix is unverified.
- Related: 9.2 (inventory's open work), FEAT.25 (inventory redesign).

### User answer, 2026-10-15

"I'd prefer to drag flask towards the lantern. Issue is - there might be multiple lanterns. The command that iterates
using 1.lantern 2.lantern etc. We have to know exactly which lantern we are 'selecting' using the drag and drop, and
this might not always be easiest solution. Something like a small question dialog with 1.lantern (worn on belt),
2.lantern etc for selection may be offered."
Decision: drag the oil flask onto a lantern (inventory or equipped) sends `fill <N.lantern> <flask>` with the exact
MUME index of the dropped-on lantern. Where the target can't be resolved to one index (several alike, the drop
ambiguous) or the flask is used from its menu, a small chooser lists the candidates in MUME's order with where each
is (`1.lantern (worn on belt)`, `2.lantern (carried)`). Index ordering must follow MUME's own (equipment vs
inventory) and be checked against a live reply.

### Feature discussion, 2026-10-17

Built in FEAT.25 step 3 (2026-10-17, feature discussion): the 2026-10-15 answer stands (drag the flask onto a lantern, chooser when ambiguous). MUME's fill reply is not captured: show the game line as is and list it to teach MMapper (FEAT.25 decision 15); the user captures one live fill.

## Handoff / resume

Updated: 2026-10-17
Branch: `feat25-step3-actions-2026-10-17` (with FEAT.25 step 3; see FEAT.25 "Handoff: step 3")
Implemented: the `oil` kind (`data/items/categories.json`: "dark coloured flask" and a few plain spellings, category
Tool, ahead of the potion rule): no Drink, Sip or Pour. Dragged onto a lantern worn (belt, Hand) or carried, the flask
sends `fill <N.lantern> <flask>` with both numbered as MUME counts worn and then carried, the lantern always numbered
(`InventoryModel.worn_then_carried()`, `Inventory.fill_lantern()`). A small chooser at the pointer
(`InventoryWindow.choose_lantern()`) lists `1.lantern (worn on belt)`, `2.lantern (carried)` when the lantern dropped on
is one of several alike in one row, and for the flask's own Fill lantern…. The lantern's Fill with oil is unchanged
(`fill <role>.<lantern>`, MUME choosing the source). MUME's reply is not read (MMapper tracks `fill` with no success):
it is shown as the game's line and kept in `user://unread_item_lines.txt` (FEAT.25 decision 15).
Validation: `tests/inventory_actions_smoke.gd` (the flask's kind and menu, the lanterns' order and labels, the drop on
a carried and on a worn lantern, the chooser from the menu and for two alike).
Next action: the user's live check.
Live checks (user): fill a lantern from the flask once; tell whether MUME takes `fill 1.lantern flask` (two
arguments, not in the help), whether worn-then-carried numbering picks the right lantern, and MUME's exact reply, so
that MMapper can read a FILL success.
Proposed TODO / changelog text: FEAT.31 the oil flask fills a lantern by a drag onto it or a chooser.
