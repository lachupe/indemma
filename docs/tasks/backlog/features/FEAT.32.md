---
id: "FEAT.32"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.32"
owner: "unassigned"
closed: "2026-12-17"
---

# FEAT.32 — Sell your own items in a shop from the inventory, not only the shop window's Yours tab
## Goal and scope

The user (TODO list, 2026-10-14): "selling your own items in the shops should be possible"

Selling is built, but only inside the shop window, and only reachable by Trade on a shopkeeper; the window always
opens on "For sale". The inventory window knows nothing of shops and has no Sell or Value. So in play the user does
not find a way to sell. Nothing in the 2026-10-14 capture shows a sell attempt (one `Shop.List` at 23:12:58).

- Shop window: `src/runtime/hud/shop_window.gd:3-23` (header: the "Yours" tab with Value, Sell per row, "Sell ticked"),
  tabs :106-107, "Sell ticked" :66 and :171-173, `sellable()` :494-502 (filtered by `TRADE_BUYS`), `rebuild_yours()`
  :504-539 (buttons :530-535), `sell()` :557-580 (asks before a stack, one `shop.sell`), enabling :683-699,
  `show_tab()` :268.
- Only carried items are offered: `carried()` in `src/runtime/hud/trade_windows.gd:262-281` reads `char_items.inventory`, so
  worn items cannot be sold without removing them.
- Opening: `src/runtime/hud/subject_verbs.gd:43`, `src/runtime/features/notable_mobs.gd:60` ("Trade with %s"),
  `src/runtime/hud/trade_windows.gd:122-130`. Shop flags of the room: `trade_windows.gd:228-240`.
- Inventory verbs: `src/runtime/hud/inventory_window.gd:819-898` (`show_actions_menu()`, `add_item_actions()`); Sell is
  listed missing in `docs/inventory.md:334-338` and 9.2.
- MMapper: `shop.sell` implemented (`/home/db/mume/MMapper/src/frontend/TradeOperations.cpp:342-356`, at most 50
  steps, `TradeOperations.h:138`); deal parsing `src/parser/TradeLines.h:113-114`. `shop.value` is refused
  "unsupported" (`TradeOperations.cpp:391`; `TradeLines.h:115-116`: VALUE reply "never seen in a log"), so the
  window's Value button comes back refused (`src/runtime/session/trade_state.gd:259-273`).
- Spec: `docs/specs/mmapper_frontend_protocol_spec.md` section 34 (from :3533; `shop.sell` :3754; unsupported list
  :3761). Design: `docs/shops-and-guilds.md` "The shop window" (:273).

Proposed shape (menu entries only, no new keys):
- In a shop room (room shop flag), an inventory item's menu gets "Sell" (and "Value" once MMapper supports it),
  greyed when `state.supports()` says no, going through TradeState `shop.sell` with the item's selector and the shop
  window's ask-first rule for stacks.
- Optionally "Sell in shop..." opens the shop window on the Yours tab.
- Worn items: "Remove and sell" later, not in this task.

Question for the user: Sell in the item menu (in shop rooms), or a clearer way into the shop window's Yours tab, or
both?

## Acceptance

- In a shop room, selling a carried item is reachable from the item's menu and from the shop window; the deal is
  confirmed by MUME's reply (Shop.Deal) and the item leaves the inventory.
- Outside a shop room no Sell entry appears.
- A stack asks before selling, as the shop window does now.

## Validation

- A mapless smoke: shop-room flags + inventory give a Sell entry that sends `shop.sell` with the right selector; none
  outside a shop. `tools/quick_gate.sh <that smoke>`.
- Live (user): sell one item in a Fornost or Bree shop; shop v1 itself is still "not yet tried live" (10.1).

## Decisions and evidence

- Investigation 2026-10-14 (records/user-todo-1014), code only.
- Related: 10.1 (shops v1, needs-review, not yet tried live; next: value/show/mend/resize), 9.2 (Mend, Resize,
  Value and Sell missing from the item menu), FEAT.25.

### User answer, 2026-10-15

"Selling (and offer command too, with response) should be possible in inventory dialog and also possible in shop
dialog, you should be able to offer and sell inventory. Not from backpack, not from equip."
Decision: both places. In a shop room, an inventory item (carried only: not inside a container, not worn) has
Offer and Sell; the shop window's Yours tab has the same. Offer sends `value <item>` and shows the shopkeeper's
reply (the price) next to the item / in the window, not only in the log; Sell sends `sell <item>`. Items inside a
backpack or equipped are not offered.

### Feature discussion, 2026-10-17

Built in FEAT.25 step 3 (2026-10-17, feature discussion): the 2026-10-15 answer stands. Offer needs MMapper to read the `value` reply (never captured): until then show the game line that follows, as is, and list it to teach MMapper (FEAT.25 decision 15). A stack sells whole by drag, Shift+drag asks the amount (FEAT.25 decision 30).

## Handoff / resume

Updated: 2026-10-17
Branch: `feat25-step3-actions-2026-10-17` (with FEAT.25 step 3); MMapper `db/quiet-value-2026-10-17`
Implemented: in a room MMapper flags as a shop (`TradeWindows.in_shop()`), a carried thing (not in a container, not
worn) has Offer and Sell in its menu, and a Sell target stands in the carried list's toolbar. **Offer** sends `value
<item>` as a quiet read (`TradeWindows.offer()`; MMapper now lets `value` through, whole word only): MMapper does not
read the reply into a Shop.Deal yet, so the keeper's line is shown as it came beside the carried row, in the status
line and beside the row in the shop window's Yours tab (its Value button is now Offer), kept in
`TradeState.offer_lines` and in `user://unread_item_lines.txt` to teach MMapper (FEAT.25 decision 15). Without the quiet
read, or where MMapper refuses `value` as not allowed, it goes typed and the answer prints in the Log. **Sell** is
MMapper's shop.sell, one selector per copy, last first (`Inventory.sell_item()`, `TradeWindows.sell_carried()`): one
from the menu, a stack whole on the Sell target, Shift+drag asking how many (FEAT.25 decision 30); the sale's line is
said and the listings read again.
Validation: `tests/inventory_actions_smoke.gd` (Offer/Sell only in a shop and only on carried things, the quiet
`value`, its line beside the row and in the status line, the typed fallback, Sell one and a stack, a refused sale,
the shop window's Offer); `shop_window_smoke` and `trade_windows_smoke` updated (Offer sends `value`, no trade request;
a Shop.Deal of kind value without its item is the offered row's).
Next action: the user's live check; then MMapper reads the `value` reply into a Shop.Deal (TradeLines VALUE).
Live checks (user): in a Bree or Fornost shop Offer a thing and tell the keeper's exact `value` line; Sell one thing
from the menu and a stack on Sell; whether the deal and the inventory update.
Proposed TODO / changelog text: FEAT.32 Offer and Sell for carried things in shops, from the inventory and the shop
window.

## Question for the user

Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

## Closed 2026-12-17 (oldest-ticket audit)

Verdict recorded: the user, 2026-12-16, on the question "is it right when you try it?": "Yes, do as you said, close and put stuff on acceptance tab." Landed: Offer and Sell for carried things in shops (`TradeWindows.offer()`, `TradeWindows.sell_carried()`, `Inventory.sell_item()`), `tests/inventory_actions_smoke.gd` on origin/main. The MMapper `value` reply reading (Shop.Deal) stays a follow-up for the acceptance tab, not this record.
