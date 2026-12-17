---
id: "FIX.221"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.221"
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-11-22: MMapper headerKeyword() and ownContainerHeadersTest are on db/frontend-protocol-impl; the client's tab title is 'Sable pouch' (inventory_window.gd:680-684)."
verified_before: "2026-12-02"
---

# FIX.221 — Sable pouch contents never load; its tab titled Sable
## Goal and scope

The user, 2026-10-16: `examine equipment.pouch` answered a normal listing (13 lines) headed
`In your sable pouch (worn on belt):`, yet the tab, titled "Sable", never filled.

Reproduced in MMapper's `ItemBlockTracker` with the exact text: the listing came out with keyword `sable` and
no target. Cause (MMapper): `containerKeyword("sable pouch")` returns the *first* container noun of its list,
and "sable" is one (a sable is itself a belt container), so the header named a sable. The look's word "pouch"
does not name a "sable" (`namesContainer`), so the listing was not tied to the look: no `target`. The client
drops a listing that has a snapshot id but no target (`InventoryModel.set_container()`: the protocol never
guesses which of several pouches a header means), and the look ended unanswered. The pager was not involved
(13 lines), and the client's own selector, `equipment.pouch`, was right.

The tab title "Sable" came from a special case in `InventoryWindow.tab_title()` that put the name's first
word for anything with "sable" in it.

## Acceptance

- A header of the player's own container is named by its last container noun before " with ": "sable pouch"
  is a pouch, "silvan sable" a sable, "keyring with …" a keyring.
- A look ties to the header when its word names the header's noun or any word of the header's name
  (`examine equipment.sable` is answered by the same header); a look at something else is not given it.
- The client fills the sable pouch's own tab (not the small pouch's); the tab is titled "Sable pouch".

## Validation

MMapper `TestItemLines::ownContainerHeadersTest` (the user's 13-line listing for `equipment.pouch`,
`equipment.sable` and `pouch`; a look at the backpack gets no target); the existing `examineStacksTest`
still passes. Indemma `tests/inventory_smoke.gd` (title "Sable pouch"; the listing with target
`equipment.pouch` fills `used|pouch|1` and leaves `used|pouch|2` alone). Live: the user's examine.

## Decisions and evidence

- Fixed where the keyword is read (`headerKeyword()` in `ItemLines.cpp`) rather than in the shared
  `containerKeyword()`, which also reads room sentences where the first noun is right.
- `namesAnyWord()` mirrors MUME, which takes any keyword of an object; it is only consulted while a look is
  waiting, and words shorter than three letters are skipped.

## Handoff / resume

Updated: 2026-10-16 (Europe/Riga)
Commit: Indemma claude/fix-inventory-dialog 40f6af079
On the MMapper side: db/fix-container-headers (from origin db/frontend-protocol-impl): Debug build OK; TestItemLines 22/22 incl. ownContainerHeadersTest; ctest 34/35, TestFont fails identically in the unchanged main checkout (ASan leak in Qt)
Implemented: MMapper names "sable pouch" a pouch and ties looks by any header word; the client titles the tab "Sable pouch"
Validation: quick_gate.sh --base=origin/main inventory_smoke PASSED on 40f6af079 (4/4: scripts_compile, architecture, overlay_source, inventory_smoke 244 checks), log /tmp/indemma-gate-491065
On the MMapper side: db/fix-container-headers (from origin db/frontend-protocol-impl): Debug build OK; TestItemLines 22/22 incl. ownContainerHeadersTest; ctest 34/35, TestFont fails identically in the unchanged main checkout (ASan leak in Qt)
Next action: the Coordinator lands both branches; the user opens the sable pouch tab live
Blockers / unverified: live MUME reply; other two-noun container names in the wild
Proposed TODO / changelog text: Inventory: the sable pouch's contents reach its tab, now titled "Sable pouch"; MMapper had read the header "sable pouch" as a sable, so the listing lost its link to the look and was dropped (FIX.221).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: MMapper headerKeyword/ownContainerHeadersTest; tab title Sable pouch inventory_window.gd:680; shots verified.
