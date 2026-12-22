---
id: "FEAT.185"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.185 — One money widget: gold, silver and copper as numbers with coin icons, used everywhere money is shown
## Goal and scope

The user, 2026-11-02 (during the live play test): "add a widget for showing money as X gold coin icon, Y silver coin icon, Z copper coin icon,
everywhere where we show money". Today money is text ("5s 7c", "≤ 2s 28c", "Purse 5s 7c", "Gold 0 · Silver 5 · Copper 56"), made by
TradeState.money() (src/runtime/session/trade_state.gd) and by the character sheet's own purse line (src/runtime/hud/character_sheet_window.gd);
prices in the shop's stock tree, the pieces, the inn's rent quote, the guild, the inventory's values and keeper lines.

One widget (a small Control, for example src/runtime/hud/money_view.gd, fed copper) shows the three denominations as a number and a coin
picture each, leaving out the zero ones, and one function gives the same as a text for places that cannot hold a widget. 1 gold = 20 silver =
2000 copper (docs of MMapper: help coins.txt), so the widget breaks copper into gold, silver, copper the way TradeState.money() does.

Open questions (asked of the user one at a time, with a recommended option first):
- The coin pictures: three small icons drawn in code (a gold, a silver, a copper disc with the HUD's look) or three generated pictures
  (bulk-image rule: the user runs those by hand). Recommended: three flat discs drawn in code first, pictures later.
- A Tree cell (the shop's stock rows) cannot hold a control: the rows draw the numbers in the cell with a tiny icon per denomination
  (Tree cell icons / custom draw) or the stock moves to a list of controls. Recommended: cell text with the coin icon as the cell
  icon of the largest denomination only, first.

## Acceptance

- One widget and one text function; every place that shows money uses them (a contract test forbids a second formatter: ratchet to 0).
- Zero denominations are left out; "0" shows as a copper coin with 0.
- The price ceilings ("up to") keep their "≤" mark.
- Unknown money stays a dash.

## Validation

A rule test on the breaking of copper into the three; the shop and sheet smokes; a live look at the shop, the sheet and the inn.

## Handoff / resume

Updated: 2026-11-02 (play-test session)
Commit: none
Implemented: nothing
Validation: none
Next action: a worker asks the two questions above, then builds the widget and moves the callers over
Blockers / unverified: the icon source (code or generated)

Built by a worker 2026-11-03 (client branch feat/money-widget 595c64b53, merged into fix/play-test-bugs-1102-2): TradeState.coin_parts() is the one breaking of
copper (1 gold = 2000 copper, 1 silver = 100), MoneyView (src/runtime/hud/money_view.gd) draws the numbers with three muted coin discs drawn in code (the
recommended answer; a Tree cell gets the largest denomination's coin as its icon), zero denominations left out, an unknown amount a dash, the "<=" mark kept;
tests/money_view_smoke.gd (breaking, widget, a ratchet forbidding a second formatter). Callers moved: the shop's purse and price column and pieces, the inn's rent,
the character sheet's purse, the inventory's give-coins buttons. Still text only: the "worth ..." deal lines, the keeper card's price, the Offer text.
Verified live 2026-11-03 (Idwar, The King's Armoury): the price column shows a gold or silver coin before each price and the purse reads "Purse 5 (silver) 7 (copper)".
The inn's rent line and the character sheet's purse were not looked at live. Closed on the user's word; the look (sizes, alignment) is the user's to judge.

Changed 2026-11-03 after the user's note ("replace 1g 2s with gold coin 1 silver coin 2"): the stock's price is three coin columns (gold, silver, copper), a coin and its count each, with the price as words kept in a hidden column
for reading and the tests; "<=" only for a ceiling, an item's own price (a single item, a piece) has none. A hand-drawn cell (TreeItem custom draw) drew nothing, hence the columns. Seen live at the King's Armoury
(spiked collar: silver 1, copper 25; fine chain mail hauberk: gold 2, silver 15). The "<=" stands between the first coin and its number; a tidier place is open.

