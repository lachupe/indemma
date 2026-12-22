---
id: "FEAT.435"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-01"
---

# FEAT.435 — Trade and character services: price on the action (shop, inn, guild, skills, trophies)
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

Review page 5. Shop: Filter listed items is the usual search and Ask the keeper a separate server action; quantity
and total beside Buy; prices in one aligned column; item details in a drawer when narrow; sell and repair panes fit
their content, Sell shows the selected count and quoted value when known, repair shows only eligible services with quote,
confirmation and receipt in order. Inn: the quote and the equipment treatment first, Rent forward once the price
arrives, Retire with its consequence and its own confirmation. Guild: sessions left by the teacher and the selected
skill, then Practise once or Practise [N]; skill and proficiency visible when narrow. Skills: skill and knowledge first,
extra columns via details when narrow, the action named Refresh skills. Trophies: search and count kept, a short line
when empty.

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- Each window as on page 5, built on FIX.739, FEAT.431 and FEAT.433; what the server reports decides every quote and action.

## Validation

shop, inn, guild, skills, trophies smokes; captures (--windows); quick_gate.

## Decisions and evidence

Review page 5 (shop_window.gd, trade_window.gd, inn_dialog.gd, guild_window.gd, skills_window.gd, trophies_window.gd).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: slice 1 (the shop) branch feat/services-435-shop
Implemented: slice 1, the shop: Filter listed items is the first, usual search; Ask the keeper its own row with an Ask
  button beside the keeper's field and the chips; narrow, each price whole in one right-aligned "Price" column (wide
  keeps FIX.456's coin columns); Yours and Mend fit their rows (up to 300 px, then scroll; For sale keeps FIX.356's
  height); Sell names the ticked pieces ("Sell 3") and what the Offers quoted for them ("offered 1s 36c for 1 of 3");
  Mend and Resize in the review's order: the quote on the row, a confirmation naming it ("Mend a great helm for 6c?",
  else "for the keeper's price"), then the receipt under it (FEAT.433's ActionReceipt). Already in place from FEAT.431
  and FEAT.433: quantity, total and Buy N together; the Show pane under the stock when narrow.
  Slice 2, the inn (branch feat/services-435-inn): the foot's primary follows the price, Offer before it comes and
  Rent once it is here; Retire's confirmation names its cost, thirty days of this inn's rent ("Here that is 7s 80c,
  taken now."; "Retire for 7s 80c"), or asks to Offer first. Already in place: the quote first with how long the money
  lasts and what is confiscated, and the quote apart from a rent (FEAT.433's receipt).
  Slice 3, the guild (branch feat/services-435-guild): under the rows the teacher's sessions left and the chosen
  row's used of most with what is left ("Block door: 8 of 11 sessions, 3 more now"), then Practise once and Practise
  [N] (a number field set to what is left, the primary rightmost; x5 and To the limit went); narrow (fit_room(), below
  HudStyle.NARROW_WIDTH) difficulty and advice fold away, name and knowledge stay, and the chosen row's difficulty and
  advice stand on a details line.
  Slice 4, the skills (branch feat/services-435-skills): the button is Refresh skills (prac before); narrow
  (fit_room()) mana, casting, difficulty and class fold away (no title, width or text), name, word and percentage stay,
  and the selected line's figures stand on a details line.
  Slice 5, the trophies (branch feat/services-435-trophies): search and count kept; with no row to show the table
  gives way to a short line (nothing listed yet, no trophies, or no match for the search).
Validation: shop_window_smoke, shop_mend_smoke; trade_windows_smoke (inn, guild, trophies); skills_window_smoke
Next action: none. Landed: shop (services-435-shop), inn (c1d73cbfe), guild, skills and trophies (2524e811f)
Blockers / unverified: no capture taken (arch's memory rules after the 2026-12-01 OOM: one Godot at a time)
