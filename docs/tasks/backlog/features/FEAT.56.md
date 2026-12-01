---
id: "FEAT.56"
kind: "feature"
status: "needs-verification"
priority: "P3"
area: "interface/inventory"
legacy_id: "FEAT.56"
owner: "unassigned"
source: "The user's look at FEAT.25 step 2, 2026-10-16"
stage: "shots"
stage_note: "landed on main: a92bf13ea (2026-10-16) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.56 Examine lock picks on pointing: each set's own upgrades on its card

## Goal and scope

The user (2026-10-16, looking at the inventory with a keyring holding a set of lock picks): "Examining lockpicks on
pointing would be great. Lockpicks have upgrades, upgrades are very different."

Pointing at a set of lock picks in the inventory (the keyring's tab, the inventory, a worn keyring's contents) should
show what examining that very set says, its upgrades included, on its item card. Two sets of the same name can differ
widely, so the card must show the set pointed at, not one description filed by name.

## What is there now

- The item card (`ItemTooltip`) shows the collector's `ItemDatabase` entry for an item, filed by name
  (`ItemDatabase.item_key()`): one description per name, examined once (`Collector`, "items"). A second set of lock
  picks with other upgrades would show the first one's words.
- The collector examines what `Char.Inventory` and `Char.Equipment` list, not what is inside a container such as
  the keyring.

## To decide and find out

- MUME's wording for a lock pick's upgrades, from a live `examine` of upgraded sets (none captured). Per the project's
  rules the reading belongs in MMapper (an examine reply associated with its exact selector, e.g.
  `examine keyring.lockpicks` or `examine 2.lockpicks`), reaching the client as an `MMapper.*` package; the client
  only shows it.
- When to send: on pointing, once per observed row (its handle), quietly, only while driving and not in a fight,
  never more than one in flight; the reply cached for that row until the listing changes.
- Whether other items with per-copy differences (upgraded weapons? enchantments) want the same.

## Acceptance

- Pointing at a set of lock picks shows that set's examine words, its upgrades readable, on its card; a second set
  shows its own.
- Nothing is sent while observing, typing a password or fighting; one pointing sends at most one examine.
- Restrained text: the card is the requested item stat card, no new play tooltip elsewhere.

## Done 2026-10-16 (branch `claude/feat-56-lockpick-examine`)

- MMapper (db/frontend-protocol-impl) already publishes what an exact-selector examine says: a quiet command
  (`MMapper.Input.Quiet`, spec section 36) is allowed for `examine <thing>`, and its `MMapper.Input.Reply` carries the
  reply's `lines`, colour removed, paired with the request id. No MMapper change was needed for the words.
- `src/runtime/hud/item_examine.gd` (new): pointing at a set (`category` lockpick, not a container) sends one quiet
  `examine inventory.N.set` / `examine equipment.N.set` through QuietRead (source "inventory window", so the Log says
  it), only while `Inventory.may_speak()` holds (driving, echo on, no trade, no fight) and no window move or choice
  is running, never with another out, never the old typed way (an MMapper without `quiet` sends nothing). The reply is
  kept per row (role, place, the listing's names and counts) until the listing changes; "not found" is kept, a
  refused or dark one is asked again on the next pointing. A grouped row is examined set by set, one per pointing.
- The card (`item_tooltip.gd`, `own`): the set's own lines instead of ItemDatabase's entry, then "Upgraded by Angdil,
  Saruman · pick +31%" or "No known upgrade · pick +25%"; a grouped row a "Set N:" line each. The showing card is
  rebuilt in place when the reply comes (`InventoryWindow.refresh_own_card()`).
- Upgrades: the eight sentences from Faine's site (the user, 2026-10-16) in `data/items/lockpick_upgrades.json`,
  plain set +25%, +3% per upgrade. Matched in the client as a labelled stub (below).
- Test: `tests/lockpick_examine_smoke.gd`.

## Remaining

- Containers: MUME's help (examine, keywords) searches only equipment, inventory and the room, so a set on a keyring
  or in a pouch cannot be examined where it lies. Its card says "Examined only when carried or worn" and nothing is
  sent. Open questions: does MUME have a way to examine a set on a keyring (the user's own case)? If not, is that
  line right, or should the card stay silent?
- Live: no `examine` of an upgraded set is captured; the sentences are Faine's and the rest of the stub descriptions
  is made up. Please capture `examine lockpicks` of upgraded sets to check the wording and the wrap.
- MMapper (proposal, not done): read the upgrade sentences there, e.g. an `upgrades` list on the planned
  `MMapper.Examine.Reply` or a small `MMapper.Char.Lockpicks` event after the reply, and the client then drops its
  table matching (`ItemExamine.upgrades_in()`).
- Other items with per-copy differences (upgraded weapons, enchantments): `ItemExamine.CATEGORIES` takes them once
  asked.
